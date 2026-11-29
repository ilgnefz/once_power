import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_dropdown/flutter_dropdown.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/enmu/date.dart';
import 'package:once_power/model/rule.dart';
import 'package:once_power/widget/base/checkbox.dart';
import 'package:once_power/widget/base/dialog.dart';
import 'package:once_power/widget/base/dropdown.dart';

/// 按日期自动分组：选一个日期来源，再勾要拼进组名的几段。
///
/// 只给「创建 / 修改 / 访问 / 拍摄」四种：最早、最晚是重命名用的派生值，
/// 拿来分组会让组名看不出究竟按哪个日期算的。
class AutoGroupDialog extends StatefulWidget {
  const AutoGroupDialog({super.key});

  @override
  State<AutoGroupDialog> createState() => _AutoGroupDialogState();
}

class _AutoGroupDialogState extends State<AutoGroupDialog> {
  static const List<DateType> _types = <DateType>[
    DateType.created,
    DateType.modified,
    DateType.accessed,
    DateType.exif,
  ];

  final DateGroupInfo info = DateGroupInfo();

  @override
  Widget build(BuildContext context) {
    return EasyDialog(
      title: context.tr(AppL10n.menuAutoDateTitle),
      padding: const .symmetric(horizontal: AppNumber.padding),
      // 要把选好的选项带回右键菜单，关窗交给 onSave 自己 pop。
      autoPop: false,
      onSave: () => Navigator.of(context).pop(info),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          EasyTextDropdown<DateType>(
            value: info.type,
            width: 112.0,
            items: <TextDropdownItem<DateType>>[
              for (final DateType type in _types)
                TextDropdownItem<DateType>(type, label: type.label),
            ],
            onChanged: (DateType value) => setState(() => info.type = value),
          ),
          EasyCheckbox(
            label: context.tr(AppL10n.menuAutoDateYear),
            checked: info.year,
            onChanged: (bool? value) =>
                setState(() => info.year = value ?? false),
          ),
          EasyCheckbox(
            label: context.tr(AppL10n.menuAutoDateMonth),
            checked: info.month,
            onChanged: (bool? value) =>
                setState(() => info.month = value ?? false),
          ),
          EasyCheckbox(
            label: context.tr(AppL10n.menuAutoDateDay),
            checked: info.day,
            onChanged: (bool? value) =>
                setState(() => info.day = value ?? false),
          ),
          EasyCheckbox(
            label: context.tr(AppL10n.menuAutoDateWeek),
            checked: info.week,
            onChanged: (bool? value) =>
                setState(() => info.week = value ?? false),
          ),
        ],
      ),
    );
  }
}
