import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

/// 预览窗口里的视频进度条。
///
/// 不用 [VideoProgressIndicator]：它的条高写死在 `LinearProgressIndicator`
/// 的 4px 里，外面套 SizedBox 也压不厚；命中区域也只有那 4px，鼠标点上去
/// 没有可点的提示，还带着「按下就跟着鼠标拖」的拖拽语义。这里自己铺一条
/// 固定高度的条，点哪儿跳哪儿，光标统一用 click。
///
/// 进度直接读 [VideoPlayerController.value]：父级已经在监听播放器并在每次
/// 位置变化时重建，这里再挂一个监听只会多刷一遍。
class VideoProgressBar extends StatelessWidget {
  const VideoProgressBar({
    super.key,
    required this.controller,
    this.height = 8,
  });

  final VideoPlayerController controller;

  /// 进度条高度。
  final double height;

  void _seekTo(double dx, double width) {
    final VideoPlayerValue value = controller.value;
    if (!value.isInitialized || width <= 0) return;
    final double relative = (dx / width).clamp(0.0, 1.0);
    controller.seekTo(value.duration * relative).catchError((Object _) {});
  }

  @override
  Widget build(BuildContext context) {
    final VideoPlayerValue value = controller.value;
    final int duration = value.duration.inMilliseconds;
    final double progress = !value.isInitialized || duration <= 0
        ? 0
        : (value.position.inMilliseconds / duration).clamp(0.0, 1.0);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        return MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (TapDownDetails details) =>
                _seekTo(details.localPosition.dx, width),
            child: SizedBox(
              height: height,
              // 两端圆头：整条一起裁，省得进度色和底色各自再算圆角。
              child: ClipRRect(
                borderRadius: BorderRadius.circular(height / 2),
                child: Stack(
                  children: [
                    const Positioned.fill(
                      child: ColoredBox(color: Colors.white),
                    ),
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: width * progress,
                      child: ColoredBox(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
