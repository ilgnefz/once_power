import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/widget/base/checkbox.dart';
import 'package:once_power/widget/base/text.dart';

/// 勾选框右侧那一行预览：占位符写成 XXXX，免得被误当成真实时间。
String _preview(
  String value,
  bool fullReplace,
  bool selfAdjust,
) {
  if (selfAdjust) return 'XXXX-XX-XX XX:XX:XX.XXX';
  if (fullReplace) {
    if (value.startsWith('0000-')) value = value.replaceFirst('0000', '1970');
    return value;
  }
  if (value.startsWith('0000-01-01')) {
    value = value.replaceFirst('0000-01-01', 'XXXX-XX-XX');
  }
  return value.replaceFirst('00:00:00.000', 'XX:XX:XX.XXX');
}

class DateTitle extends StatelessWidget {
  const DateTitle({
    super.key,
    required this.title,
    required this.value,
    required this.checked,
    required this.fullReplace,
    required this.selfAdjust,
    required this.onChanged,
  });

  final String title;
  final String value;
  final bool checked;
  final bool fullReplace;
  final bool selfAdjust;
  final ValueChanged<bool?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: AppNumber.paddingMedium,
        right: AppNumber.padding,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          EasyCheckbox(checked: checked, label: title, onChanged: onChanged),
          BaseText(
            checked ? _preview(value, fullReplace, selfAdjust) : '',
            fontSize: 13,
          ),
        ],
      ),
    );
  }
}
