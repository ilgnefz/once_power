import 'package:flutter_dropdown/flutter_dropdown.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/config/theme/theme.dart';
import 'package:once_power/constant/number.dart';

class const EasyTextDropdown<T extends Object>({
  super.key,
  required final T value,
  required final List<TextDropdownItem<T>> items,
  final double width = 120.0,
  final ValueChanged<T>? onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final double num = 10, gap = 2;
    final TextStyle textStyle = TextStyle(
      fontSize: 14,
      fontFamily: ThemeConfig.font,
    );
    final Color borderColor = Theme.of(context)
        .inputDecorationTheme
        .outlineBorder!
        .color;
    return TextDropdown<T>(
      value: value,
      items: items,
      onChanged: onChanged,
      fieldStyle: DropdownFieldStyle.of(context).copyWith(
        width: width,
        height: AppNumber.widgetHeight,
        radius: AppNumber.radius,
        backgroundColor: context.controlSurface,
        borderColor: borderColor,
        textStyle: textStyle,
        padding: .symmetric(horizontal: AppNumber.paddingMedium),
      ),
      itemStyle: DropdownItemStyle.of(context).copyWith(
        radius: AppNumber.radius,
        borderColor: borderColor,
        backgroundColor: context.controlSurface,
        maxHeight: AppNumber.widgetHeight * num + gap * (num - 1) + 8,
        itemGap: gap,
        itemHeight: AppNumber.widgetHeight,
        itemPadding: .symmetric(horizontal: AppNumber.paddingMedium),
        textStyle: textStyle,
      ),
    );
  }
}

class const EasyAnchoredDropdown<T extends Object>({
  super.key,
  required final Widget child,
  final T? value,
  required final List<AnchoredDropdownItem<T>>? items,
  final double? width,
  final TextStyle? textStyle,
  final ValueChanged<T>? onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AnchoredDropdown<T>(
      trigger: child,
      semanticsLabel: null,
      alignment: .center,
      reveal: .unfold,
      value: value,
      onChanged: onChanged,
      items: items ?? [],
      itemStyle: DropdownItemStyle.of(context).copyWith(
        width: DropdownWidth.fixed(width ?? 120.0),
        maxHeight: MediaQuery.of(context).size.height * .9,
        backgroundColor: context.controlSurface,
        borderColor: Theme.of(context)
            .inputDecorationTheme
            .outlineBorder!
            .color,
        textStyle: textStyle,
        radius: AppNumber.radius,
        itemGap: 2,
        itemHeight: AppNumber.widgetHeight - 4,
        itemPadding: .symmetric(horizontal: AppNumber.paddingMedium),
      ),
    );
  }
}
