import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';

class EasyClickText extends StatelessWidget {
  const EasyClickText({
    super.key,
    required this.label,
    this.radius = 0.0,
    this.color,
    required this.onPressed,
  });

  final String label;
  final double radius;
  final Color? color;
  final void Function() onPressed;

  @override
  Widget build(BuildContext context) {
    ThemeData theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(borderRadius: .circular(radius)),
        child: InkWell(
          mouseCursor: SystemMouseCursors.click,
          borderRadius: BorderRadius.circular(radius),
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          focusColor: Colors.transparent,
          hoverColor: Colors.transparent,
          onTap: onPressed,
          child: Container(
            alignment: .center,
            height: AppNumber.widgetHeight,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.primaryColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
