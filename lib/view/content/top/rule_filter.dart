import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_dropdown/flutter_dropdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/filter.dart' show applyFilterRules;
import 'package:once_power/core/group.dart' show infoValue;
import 'package:once_power/enmu/rule.dart';
import 'package:once_power/model/rule.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/widget/action/input.dart';
import 'package:once_power/widget/base/button.dart';
import 'package:once_power/widget/base/dialog.dart';
import 'package:once_power/widget/base/dropdown.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:once_power/widget/base/text.dart';

/// 条件过滤：一列「字段 · 比较 · 值 → 做什么」，按顺序套到整张列表上。
///
/// 和条件分组是一套字段和比较符，区别在结果：分组给文件贴组名，这里是直接
/// 把命中的移出列表、或者改它们的勾选。规则从上到下依次生效，后面的覆盖前
/// 面的 —— 所以「先把文档都选上，再把某一个文件夹的取消」是能表达的。
class FilterRuleDialog extends ConsumerStatefulWidget {
  const FilterRuleDialog({super.key});

  @override
  ConsumerState<FilterRuleDialog> createState() => _FilterRuleDialogState();
}

class _FilterRuleDialogState extends ConsumerState<FilterRuleDialog> {
  final List<FilterRule> rules = <FilterRule>[];

  @override
  Widget build(BuildContext context) {
    return EasyDialog(
      // 一行四个控件，默认宽度放不下。
      width: 608.0,
      title: context.tr(AppL10n.conditionFilter),
      padding: const .symmetric(horizontal: AppNumber.padding),
      // 「添加条件」和「取消 / 保存」同一行：条件多了内容会滚，按钮放内容
      // 末尾的话得滚到底才点得到。
      extraButton: EasyButton(
        label: context.tr(AppL10n.menuRule),
        onPressed: _add,
      ),
      onSave: () => applyFilterRules(ref, rules),
      child: rules.isEmpty
          ? BaseText(context.tr(AppL10n.filterEmpty))
          : SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppNumber.spaceSmall,
                children: [
                  for (final FilterRule rule in rules)
                    _FilterRuleItem(
                      key: ObjectKey(rule),
                      rule: rule,
                      onChanged: () => setState(() {}),
                      onDelete: () => setState(() => rules.remove(rule)),
                    ),
                ],
              ),
            ),
    );
  }

  /// 新规则拿列表里第一个文件的对应字段当起手式。
  ///
  /// 空值在「包含」下等于匹配全部，默认给个真实的值，用户改起来有参照，
  /// 也不会手一滑就把整张列表选走 / 移走。
  void _add() {
    const InfoType info = InfoType.name;
    final List<FileInfo> files = ref.read(sortListProvider);
    setState(() {
      rules.add(
        FilterRule(
          info: info,
          value: files.isEmpty ? '' : infoValue(info, files.first),
        ),
      );
    });
  }
}

/// 一行条件：`字段 · 比较 · 值 → 动作`。
class _FilterRuleItem extends StatelessWidget {
  const _FilterRuleItem({
    super.key,
    required this.rule,
    required this.onChanged,
    required this.onDelete,
  });

  final FilterRule rule;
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
            // 换字段时把比较符退回文本比较：日期专有的「早于 / 晚于」
            // 挂在文本字段上没有意义。
            if (!value.isDate && rule.operator.isDateOnly) {
              rule.operator = CompareOperator.contain;
            }
            onChanged();
          },
        ),
        EasyTextDropdown<CompareOperator>(
          value: rule.operator,
          // 英文「Not contains」比中文长，太窄会被省略号吃掉。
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
        // 输入框按比例分剩下的宽度：换语言、改弹窗宽度都不用重算一遍。
        Expanded(
          flex: 5,
          child: EasyInput(
            hintText: context.tr(AppL10n.ruleValue),
            value: rule.value,
            onChanged: (String value) {
              rule.value = value;
              onChanged();
            },
          ),
        ),
        EasyTextDropdown<FilterAction>(
          value: rule.action,
          width: 104.0,
          items: <TextDropdownItem<FilterAction>>[
            for (final FilterAction item in FilterAction.values)
              TextDropdownItem<FilterAction>(item, label: item.label),
          ],
          onChanged: (FilterAction value) {
            rule.action = value;
            onChanged();
          },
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
