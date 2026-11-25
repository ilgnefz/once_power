import 'package:material_ui/material_ui.dart';

/// 只负责 hover 高亮、不接管点击的容器。
///
/// 想给一个本身已被父级接管点击的组件（例如 `AnchoredDropdown` 的触发器，
/// 它自带 `GestureDetector`）加悬停反馈时，别用 `InkWell`：
///
/// - `InkWell` 没有 `onTap` 时 `enabled == false`，hover 高亮根本不触发；
/// - 一旦给了 `onTap`，它和父级的点击手势在同一竞技场竞争，内层会赢，
///   父级就收不到点击了（dropdown 打不开）。
///
/// 这里用 `MouseRegion` + `AnimatedContainer`：只感知鼠标进出、不注册任何手势，
/// 点击自然下沉给父级。默认用主题的 `hoverColor`，与 `InkWell` 的悬停色一致。
class const HoverBox({
  super.key,
  required final Widget child,
  final double? width,
  final double? height,
  final BorderRadius? borderRadius,
  final Color? color,
  final Duration duration = const Duration(milliseconds: 120),
}) extends StatefulWidget {
  @override
  State<HoverBox> createState() => _HoverBoxState();
}

class _HoverBoxState extends State<HoverBox> {
  bool _hovered = false;

  void _setHovered(bool value) {
    if (!mounted || _hovered == value) return;
    setState(() => _hovered = value);
  }

  @override
  Widget build(BuildContext context) {
    final Color hoverColor = widget.color ?? Theme.of(context).hoverColor;
    return MouseRegion(
      onEnter: (_) => _setHovered(true),
      onExit: (_) => _setHovered(false),
      child: AnimatedContainer(
        duration: widget.duration,
        width: widget.width,
        height: widget.height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _hovered ? hoverColor : Colors.transparent,
          borderRadius: widget.borderRadius,
        ),
        child: widget.child,
      ),
    );
  }
}
