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

/// 翻页后封面的延迟。视频通常几十毫秒就初始化完，这段时间不画封面
/// 就能直接从旧视频切到新视频；超过它还没好才拿封面顶住，避免空窗。
const Duration _coverDelay = Duration(milliseconds: 250);

/// 视频预览播放器。
///
/// 照搬旧版：fvp 在 Windows 上是原生解码器，initialize 还没返回就 dispose
/// 会崩（进程级、Dart 抓不到）。所以把播放器创建放进独立 zone 兜住销毁后的
/// 原生回调，并等初始化落地（超时兜底）再释放，错开几十毫秒降低并发创建/销毁
/// 的概率。
class PreviewVideo extends ConsumerStatefulWidget {
  const PreviewVideo({
    super.key,
    required this.file,
    required this.id,
    this.thumbnail,
    this.delayCover = false,
  });

  final String file;

  /// 封面要写回哪一条文件记录：走 provider 按 id 更新，只重建这一格。
  final String id;

  /// 网格里那一格正在显示的封面。播放器初始化前先画它，转场就是
  /// 「封面 → 视频」连续切换，不会露出预览页底色。
  final Uint8List? thumbnail;

  /// 翻页后的新视频：延迟 [_coverDelay] 才画封面。视频加载快的话
  /// 根本看不到封面，不会出现「封面一闪又变视频」。
  final bool delayCover;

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
  Timer? _coverTimer;

  /// 首次打开立刻画封面；翻页后等一会儿，让快加载的视频直接上屏。
  late bool _showCover;

  /// 当前占着原生解码器的预览播放器。AnimatedSwitcher 翻页时会先建新 widget
  /// 再撤旧的，两套 mdk 播放器同时建 / 拆在 Windows 上会直接崩进程。
  /// 新实例必须先让旧实例释放完，再 initialize。
  static _PreviewVideoState? _active;
  Completer<void>? _released;

  /// 释放这个播放器，返回的 Future 在原生资源拆完后才完成。
  /// 可能被新实例和自己的 dispose 各调一次，用同一个 Completer 合并。
  Future<void> _release() {
    final Completer<void> done = _released ??= Completer<void>();
    final Future<void> initializing = _initializeFuture ?? Future<void>.value();
    initializing
        .timeout(const Duration(seconds: 5), onTimeout: () {})
        .whenComplete(() async {
          // 旧版经验值：给解码线程一点时间收完在途事件再拆，否则可能踩到
          // initialize 还没落地的原生播放器。
          await Future<void>.delayed(const Duration(milliseconds: 80));
          try {
            _controller.pause().catchError((Object _) {});
          } catch (_) {}
          try {
            await _controller.dispose().timeout(const Duration(seconds: 5));
          } catch (_) {}
          if (_textureId != null) untrackVideoPlayer(_textureId!);
          if (!done.isCompleted) done.complete();
        });
    return done.future;
  }

  @override
  void initState() {
    super.initState();
    _showCover = !widget.delayCover;
    if (widget.delayCover) {
      _coverTimer = Timer(_coverDelay, () {
        if (mounted && !_controller.value.isInitialized) {
          setState(() => _showCover = true);
        }
      });
    }
    final _PreviewVideoState? previous = _active;
    _active = this;
    runZonedGuarded(
      () {
        _controller = VideoPlayerController.file(File(widget.file));
        _controller.addListener(_onVideoChanged);
        // 等上一个预览播放器真正拆完再建新的；没有上一个就立刻开始。
        final Future<void> gate = previous?._release() ?? Future<void>.value();
        _initializeFuture = gate
            .then((_) async {
              if (_disposed) return;
              await _controller.initialize().timeout(
                const Duration(seconds: 10),
                onTimeout: () => throw StateError('initialize timeout'),
              );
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
      showCoverUpdatedNotification();
    } catch (_) {
      if (!mounted) return;
      showCoverFailedNotification();
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _coverTimer?.cancel();
    _controller.removeListener(_onVideoChanged);
    // 不在这里直接 dispose：新视频可能正等着这次释放，统一走 _release，
    // 完成后再把闸门交给它。
    unawaited(_release());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 翻页转场期间旧 widget 还可能被父级重建一次，此时播放器已经交给
    // _release 拆掉了，绝不能再去拿它的 textureId 建 Texture。
    if (_disposed) return const SizedBox.expand();
    if (_error) return ErrorImage(file: widget.file, isPreview: true);
    if (!_controller.value.isInitialized) {
      if (_showCover) {
        final Uint8List? cover = widget.thumbnail;
        if (cover != null && cover.isNotEmpty) {
          // 和网格同一张图，撑满可用区域后按 contain 居中，跟下面的
          // FittedBox + VideoPlayer 对齐，切到视频时不会有跳变。
          return SizedBox.expand(
            child: Image.memory(
              cover,
              key: ValueKey(widget.id),
              fit: BoxFit.contain,
              gaplessPlayback: true,
            ),
          );
        }
      }
      // 封面还没到点（或根本没有封面）时用加载图占位。延迟和封面一致，
      // 快加载的视频一帧占位都不会出现。
      return Center(
        child: DelayedLoadingImage(
          isPreview: true,
          delay: _showCover ? Duration.zero : _coverDelay,
        ),
      );
    }
    if (_controller.value.hasError) {
      return Center(child: ErrorImage(isPreview: true, file: widget.file));
    }
    return Column(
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
    );
  }
}
