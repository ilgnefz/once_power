import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:once_power/config/theme/title_bar.dart';
import 'package:once_power/constant/icon.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/constant/text.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:window_manager/window_manager.dart';

class TitleBarView extends StatefulWidget {
  const TitleBarView({super.key});

  @override
  State<TitleBarView> createState() => _TitleBarViewState();
}

class _TitleBarViewState extends State<TitleBarView> with WindowListener {
  bool isMax = false;
  late TitleBarTheme? theme;

  @override
  void initState() {
    super.initState();
    // 最大化状态跟着窗口事件走，不再靠点击时自己取反：双击标题栏、拖到屏幕
    // 顶端吸附、系统快捷键都会改到它，自己记的那份会和实际状态分叉。
    windowManager.addListener(this);
    // 启动时可能已经是最大化（设置里开了）：异步读一次补上初始值。
    unawaited(
      windowManager.isMaximized().then((bool value) {
        if (mounted && value != isMax) setState(() => isMax = value);
      }),
    );
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    super.dispose();
  }

  @override
  void onWindowMaximize() {
    if (mounted) setState(() => isMax = true);
  }

  @override
  void onWindowUnmaximize() {
    if (mounted) setState(() => isMax = false);
  }

  void minimize() => unawaited(windowManager.minimize());

  void maximizeOrUnmaximize() =>
      unawaited(isMax ? windowManager.unmaximize() : windowManager.maximize());

  void close() => unawaited(windowManager.close());

  void startDragging() => unawaited(windowManager.startDragging());

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TitleBarTheme? titleBarTheme = theme.extension<TitleBarTheme>();
    final Color? color = titleBarTheme?.iconColor;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onPanStart: (details) => startDragging(),
      onDoubleTap: maximizeOrUnmaximize,
      child: Container(
        width: double.infinity,
        height: AppNumber.titleBarHeight,
        padding: .only(left: AppNumber.paddingMedium),
        child: Row(
          children: [
            Stack(
              fit: .loose,
              children: [
                Positioned(
                  top: 6,
                  left: 6,
                  child: Container(width: 14, height: 14, color: Colors.white),
                ),
                BaseIcon(
                  svg: AppIcons.logo,
                  size: AppNumber.logo,
                  color: theme.colorScheme.primary,
                ),
              ],
            ),
            const SizedBox(width: AppNumber.spaceSmall),
            Text(AppText.appName, style: titleBarTheme?.textStyle),
            const Spacer(),
            TitleBarIcon(
              svg: AppIcons.minimize,
              color: color,
              onPressed: minimize,
            ),
            TitleBarIcon(
              svg: isMax ? AppIcons.unmaximize : AppIcons.maximize,
              color: color,
              onPressed: maximizeOrUnmaximize,
            ),
            TitleBarIcon(svg: AppIcons.close, color: color, onPressed: close),
          ],
        ),
      ),
    );
  }
}

class TitleBarIcon extends StatelessWidget {
  const TitleBarIcon({
    super.key,
    required this.svg,
    required this.color,
    required this.onPressed,
  });

  final String svg;
  final Color? color;
  final void Function() onPressed;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      mouseCursor: SystemMouseCursors.click,
      onTap: onPressed,
      child: Container(
        width: AppNumber.titleBarIconWidth,
        alignment: Alignment.center,
        child: BaseIcon(svg: svg, size: AppNumber.titleBarIcon, color: color),
      ),
    );
  }
}
