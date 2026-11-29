import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_dropdown/flutter_dropdown.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/group.dart';
import 'package:once_power/enmu/rule.dart';
import 'package:once_power/model/rule.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/widget/action/input.dart';
import 'package:once_power/widget/base/dropdown.dart';
import 'package:once_power/widget/base/icon.dart';

/// 一行条件：`字段 · 比较 · 值 → 组名`。
///
/// 换字段时把「值」重新填成这个文件在该字段上的实际值：用户改成「文件夹」
/// 之后还要自己去复制路径，比不填更烦；这个值本来也只是起手式，随时能改。
class GroupRuleItem extends StatelessWidget {
  const GroupRuleItem({
    super.key,
    required this.file,
    required this.rule,
    required this.onChanged,
    required this.onDelete,
  });

  final FileInfo file;
  final GroupRule rule;
  final void Function() onChanged;
  final void Function() onDelete;

  List<CompareOperator> get _operators => rule.info.isDate
      ? CompareOperator.values
      : const <CompareOperator>[
          CompareOperator.contain,
          CompareOperator.notContain,
          CompareOperator.equal,
          CompareOperator.notEqual,
        ];

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: AppNumber.spaceSmall,
      children: [
        EasyTextDropdown<InfoType>(
          value: rule.info,
          width: 104.0,
          items: <TextDropdownItem<InfoType>>[
            for (final InfoType item in InfoType.values)
              TextDropdownItem<InfoType>(item, label: item.label),
          ],
          onChanged: (InfoType value) {
            rule.info = value;
            if (!value.isDate && rule.operator.isDateOnly) {
              rule.operator = CompareOperator.contain;
            }
            rule.value = infoValue(value, file);
            onChanged();
          },
        ),
        EasyTextDropdown<CompareOperator>(
          value: rule.operator,
          // 英文的「Not contains」比中文长，太窄会被省略号吃掉。
          width: 116.0,
          items: <TextDropdownItem<CompareOperator>>[
            for (final CompareOperator item in _operators)
              TextDropdownItem<CompareOperator>(item, label: item.label),
          ],
          onChanged: (CompareOperator value) {
            rule.operator = value;
            onChanged();
          },
        ),
        // 两个输入框按比例分剩下的宽度：换语言、改弹窗宽度都不用再算一遍。
        Expanded(
          flex: 5,
          child: EasyInput(
            hintText: tr(AppL10n.ruleValue),
            value: rule.value,
            onChanged: (String value) {
              rule.value = value;
              onChanged();
            },
          ),
        ),
        Expanded(
          flex: 4,
          child: EasyInput(
            hintText: tr(AppL10n.groupHint),
            value: rule.group,
            onChanged: (String value) {
              rule.group = value;
              onChanged();
            },
          ),
        ),
        ClickIcon(
          onPressed: onDelete,
          icon: Icons.close_rounded,
          iconSize: 14,
          size: 24,
          color: Colors.black26,
        ),
      ],
    );
  }
}
