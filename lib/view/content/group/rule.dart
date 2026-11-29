import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/group.dart';
import 'package:once_power/enmu/rule.dart';
import 'package:once_power/model/rule.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/widget/base/button.dart';
import 'package:once_power/widget/base/dialog.dart';

import 'rule_item.dart';

/// 条件分组：一列「字段 · 比较 · 值 → 组名」，按顺序套到已勾选的文件上。
///
/// 规则从上到下依次生效，后命中的覆盖前面的 —— 所以「先按扩展名分组，再把
/// 某个文件夹单独拎出来」这种写法是能表达的，只要把更具体的规则放后面。
class RuleGroupDialog extends ConsumerStatefulWidget {
  const RuleGroupDialog({super.key, required this.file});

  /// 右键的那条：新建规则时拿它的实际值当起手式。
  final FileInfo file;

  @override
  ConsumerState<RuleGroupDialog> createState() => _RuleGroupDialogState();
}

class _RuleGroupDialogState extends ConsumerState<RuleGroupDialog> {
  final List<GroupRule> rules = <GroupRule>[];

  @override
  Widget build(BuildContext context) {
    return EasyDialog(
      // 一行四个控件，默认宽度放不下。
      width: 608.0,
      title: context.tr(AppL10n.menuRuleGroup),
      padding: const .symmetric(horizontal: AppNumber.padding),
      // 「添加条件」和「取消 / 保存」同一行：规则多了以后内容会滚，按钮
      // 放内容末尾的话得滚到底才点得到。
      extraButton: EasyButton(
        label: context.tr(AppL10n.menuRule),
        onPressed: _add,
      ),
      onSave: () => ruleGroupFiles(ref, rules),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppNumber.spaceSmall,
          children: [
            for (final GroupRule rule in rules)
              GroupRuleItem(
                key: ObjectKey(rule),
                file: widget.file,
                rule: rule,
                onChanged: () => setState(() {}),
                onDelete: () => setState(() => rules.remove(rule)),
              ),
          ],
        ),
      ),
    );
  }

  void _add() {
    const InfoType info = InfoType.name;
    setState(() {
      rules.add(GroupRule(info: info, value: infoValue(info, widget.file)));
    });
  }
}
