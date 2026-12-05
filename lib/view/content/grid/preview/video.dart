import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/icon.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/format.dart';
import 'package:once_power/core/notification.dart';
import 'package:once_power/core/thumbnail.dart';
import 'package:once_power/core/video_session.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:once_power/widget/base/text.dart';
import 'package:video_player/video_player.dart';

import '../error.dart';
import '../loading.dart';
import 'progress.dart';

/// 视频预览播放器。
///
/// 照搬旧版：fvp 在 Windows 上是原生解码器，initialize 还没返回就 dispose
/// 会崩（进程级、Dart 抓不到）。所以把播放器创建放进独立 zone 兜住销毁后的
/// 原生回调，并等初始化落地（超时兜底）再释放，错开几十毫秒降低并发创建/销毁
/// 的概率。
class PreviewVideo extends ConsumerStatefulWidget {
  const PreviewVideo({super.key, required this.file, required this.id});

  final String file;

  /// 封面要写回哪一条文件记录：走 provider 按 id 更新，只重建这一格。
  final String id;

  @override
  ConsumerState<PreviewVideo> createState() => _PreviewVideoState();
}

class _PreviewVideoState extends ConsumerState<PreviewVideo> {
  late VideoPlayerController _controller;
  Future<void>? _initializeFuture;
  bool _disposed = false;
  bool _error = false;
  bool _capturing = false;
  int? _textureId;
  Duration _total = Duration.zero;
  Duration _current = Duration.zero;

  @override
  void initState() {
    super.initState();
    runZonedGuarded(
      () {
        _controller = VideoPlayerController.file(File(widget.file));
        _controller.addListener(_onVideoChanged);
        _initializeFuture = _controller
            .initialize()
            .then<void>((_) {
              if (_disposed) return;
              // 登记纹理：hot restart 不会走 dispose，下次启动要靠这个 id
              // 把还留在原生的播放器释放掉。
              final int textureId = playerIdOf(_controller);
              if (textureId >= 0) {
                _textureId = textureId;
                trackVideoPlayer(textureId);
              }
              _controller.play().catchError((Object _) {});
              _total = _controller.value.duration;
              if (mounted) setState(() {});
            })
            .catchError((Object _) {
              if (_disposed || !mounted) return;
              setState(() => _error = true);
            });
      },
      (Object error, StackTrace stack) {
        // 播放器销毁后原生仍可能推状态过来，这类事件忽略即可。
        debugPrint('[PreviewVideo] 忽略播放器销毁后的原生事件: $error');
      },
    );
  }

  void _onVideoChanged() {
    if (_disposed || !mounted) return;
    if (_controller.value.isCompleted) {
      _controller.pause().catchError((Object _) {});
    }
    _current = _controller.value.position;
    setState(() {});
  }

  void _togglePlay() {
    if (_disposed || !mounted) return;
    setState(() {
      if (_controller.value.isPlaying) {
        _controller.pause().catchError((Object _) {});
      } else {
        _controller.play().catchError((Object _) {});
      }
    });
  }

  /// 把当前帧截成封面。编码和旋转处理和后台抽帧共用一条路径。
  Future<void> _captureFrame() async {
    if (_disposed || !mounted || _capturing) return;
    if (!_controller.value.isInitialized) return;
    setState(() => _capturing = true);
    try {
      final Uint8List bytes = await captureVideoFrame(_controller);
      if (!mounted) return;
      writeVideoCover(ref.container, widget.id, bytes);
      showSuccessNotification(
        context.tr(AppL10n.previewCoverUpdated),
        context.tr(AppL10n.previewCoverUpdatedBody),
      );
    } catch (_) {
      if (!mounted) return;
      showErrorNotification(
        context.tr(AppL10n.previewCoverFailed),
        context.tr(AppL10n.previewCoverFailedBody),
      );
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    if (_textureId != null) untrackVideoPlayer(_textureId!);
    _controller.removeListener(_onVideoChanged);
    (_initializeFuture ?? Future<void>.value())
        .timeout(const Duration(seconds: 5), onTimeout: () {})
        .whenComplete(() {
          Future<void>.delayed(const Duration(milliseconds: 80), () {
            try {
              _controller.pause().catchError((Object _) {});
            } catch (_) {}
            try {
              _controller.dispose();
            } catch (_) {}
          });
        });
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error) return ErrorImage(file: widget.file, isPreview: true);
    if (!_controller.value.isInitialized) {
      return const Center(child: LoadingImage(isPreview: true));
    }
    if (_controller.value.hasError) {
      return Center(child: ErrorImage(isPreview: true, file: widget.file));
    }
    return ColoredBox(
      color: Colors.black,
      child: Column(
        mainAxisSize: .min,
        children: [
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.contain,
                child: SizedBox(
                  width: _controller.value.size.width,
                  height: _controller.value.size.height,
                  child: VideoPlayer(_controller),
                ),
              ),
            ),
          ),
          Row(
            children: [
              ClickIcon(
                icon: _controller.value.isPlaying
                    ? Icons.pause_circle_filled_rounded
                    : Icons.play_circle_fill_rounded,
                size: 40.0,
                iconSize: 24.0,
                color: Colors.white,
                shadows: const [
                  BoxShadow(
                    color: Colors.black54,
                    blurRadius: 8,
                    spreadRadius: 2,
                  ),
                ],
                onPressed: _togglePlay,
              ),
              Expanded(child: VideoProgressBar(controller: _controller)),
              const SizedBox(width: AppNumber.space),
              BaseText(
                formatVideoTime(_total, _current),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(width: AppNumber.spaceSmall),
              ClickIcon(
                svg: AppIcons.screenshot,
                tip: context.tr(AppL10n.previewCaptureFrame),
                placement: .up,
                size: 40.0,
                iconSize: 22.0,
                color: Colors.white,
                shadows: const [
                  BoxShadow(
                    color: Colors.black54,
                    blurRadius: 8,
                    spreadRadius: 2,
                  ),
                ],
                onPressed: _capturing ? null : _captureFrame,
              ),
              const SizedBox(width: AppNumber.spaceSmall),
            ],
          ),
        ],
      ),
    );
  }
}
