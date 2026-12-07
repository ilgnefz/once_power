import 'package:flutter_anchored_overlay/flutter_anchored_overlay.dart';
import 'package:flutter_svg/svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/icon_data.dart';

import 'tooltip.dart';

class const BaseIcon({
  super.key,
  final IconData? icon,
  final String? svg,
  final double? size,
  final Color? color,
  final List<Shadow>? shadows,
}) extends StatelessWidget {
  this : assert(icon != null || svg != null, 'icon or svg must be provided');

  @override
  Widget build(BuildContext context) {
    Color iconColor = color ?? Theme.of(context).iconTheme.color!;
    // 图标都打进了 AppIcons 字体（见 tool/icons/gen.mjs）。字体字形走引擎的
    // 字形缓存，比逐个矢量图光栅化便宜得多；只有没进字体的（目前是 logo
    // 这种双色插画）才回落成 SVG。
    final IconData? glyph = icon ?? (svg == null ? null : appIconsByPath[svg]);
    if (glyph != null) {
      return Icon(
        glyph,
        size: size ?? 20.0,
        color: iconColor,
        shadows: shadows,
      );
    }
    return SvgPicture.asset(
      svg!,
      width: size ?? 20.0,
      height: size ?? 20.0,
      colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
    );
  }
}

class const ClickIcon({
  super.key,
  final String? tip,
  final TooltipDirection placement = .right,
  final IconData? icon,
  final String? svg,
  final double? size,
  final double? iconSize,
  final Color? color,
  final List<Shadow>? shadows,
  final void Function()? onPressed,
  final void Function()? onSecondaryTap,
  final void Function()? onLongPress,
}) extends StatefulWidget {
  @override
  State<ClickIcon> createState() => _ClickIconState();
}

class _ClickIconState extends State<ClickIcon> {
  bool _pressed = false;

  void _updatePressed(bool value) {
    if (!mounted || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    Widget child = Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(24)),
        child: InkWell(
          onTap: widget.onPressed,
          onSecondaryTap: widget.onSecondaryTap,
          onLongPress: () {
            _updatePressed(false);
            widget.onLongPress?.call();
          },
          onTapDown: widget.onPressed != null || widget.onLongPress != null
              ? (_) => _updatePressed(true)
              : null,
          onTapUp: (_) => _updatePressed(false),
          onTapCancel: () => _updatePressed(false),
          onSecondaryTapDown: widget.onSecondaryTap != null
              ? (_) => _updatePressed(true)
              : null,
          onSecondaryTapUp: (_) => _updatePressed(false),
          onSecondaryTapCancel: () => _updatePressed(false),
          mouseCursor: SystemMouseCursors.click,
          borderRadius: BorderRadius.circular(28),
          highlightColor: Colors.transparent,
          splashColor: Colors.transparent,
          child: AnimatedScale(
            scale: _pressed ? 0.84 : 1,
            duration: Duration(milliseconds: _pressed ? 60 : 240),
            curve: _pressed ? Curves.easeOut : Curves.easeOutBack,
            child: Container(
              width: widget.size ?? 28,
              height: widget.size ?? 28,
              alignment: Alignment.center,
              child: BaseIcon(
                icon: widget.icon,
                svg: widget.svg,
                size: widget.iconSize ?? (widget.icon == null ? 18 : 20),
                color: widget.color ?? Theme.of(context).iconTheme.color,
                shadows: widget.shadows,
              ),
            ),
          ),
        ),
      ),
    );

    return widget.tip == null
        ? child
        : EasyTooltip(
            tip: widget.tip,
            placement: widget.placement,
            child: child,
          );
  }
}
