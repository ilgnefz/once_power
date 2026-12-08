import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/image.dart';
import 'package:once_power/constant/l10n.dart';

/// 延迟出现的加载提示。
///
/// 视频初始化常常几十毫秒就完成（本地文件、系统里有缓存），这时候动图闪一下
/// 反而比空白更晃眼。这里等 [delay] 过了还没加载好才真正画出 [LoadingImage]；
/// 加载快的话这个组件在被替换前就 dispose 了，定时器一起取消，屏幕上一帧动图
/// 都不会出现。
///
/// 和 [LoadingImage] 一样接管整块可用空间，显示 / 不显示都不会让布局跳动。
class DelayedLoadingImage extends StatefulWidget {
  const DelayedLoadingImage({
    super.key,
    required this.isPreview,
    this.delay = const Duration(milliseconds: 200),
  });

  final bool isPreview;

  /// 超过这个时间还在加载才显示。200ms 是人眼察觉不到「闪一下」的阈值。
  final Duration delay;

  @override
  State<DelayedLoadingImage> createState() => _DelayedLoadingImageState();
}

class _DelayedLoadingImageState extends State<DelayedLoadingImage> {
  Timer? _timer;
  bool _show = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.delay, () {
      if (mounted) setState(() => _show = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _show
      ? LoadingImage(isPreview: widget.isPreview)
      : const SizedBox.expand();
}

class LoadingImage extends StatelessWidget {
  const LoadingImage({super.key, required this.isPreview});

  final bool isPreview;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: isPreview
              ? UnconstrainedBox(child: Image.asset(AppImages.loading))
              : Center(
                  child: Image.asset(AppImages.loading, fit: BoxFit.contain),
                ),
        ),
        Text(
          tr(AppL10n.loading),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12),
        ),
      ],
    );
  }
}
