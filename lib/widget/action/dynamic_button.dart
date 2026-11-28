import 'package:material_ui/material_ui.dart';
import 'package:once_power/widget/base/icon.dart';

/// 只在鼠标悬停时出现的图标按钮。
///
/// 宽度跟着透明度一起动画：隐藏时占 0 宽，把位置让给菜单描述，鼠标移上去再
/// 挤出来。列表一屏几十条，按钮常驻会让每条描述都被截断。
class DynamicButton extends StatelessWidget {
  const DynamicButton({
    super.key,
    required this.isHover,
    required this.icon,
    required this.onPressed,
    this.size = 20,
    this.iconSize = 16,
    this.color,
  });

  final bool isHover;
  final IconData icon;
  final void Function() onPressed;
  final double size;
  final double iconSize;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.ease,
        width: isHover ? size : 0,
        child: IgnorePointer(
          ignoring: !isHover,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: isHover ? 1 : 0,
            child: ClickIcon(
              icon: icon,
              size: size,
              iconSize: iconSize,
              color: color ?? Colors.grey,
              onPressed: onPressed,
            ),
          ),
        ),
      ),
    );
  }
}
