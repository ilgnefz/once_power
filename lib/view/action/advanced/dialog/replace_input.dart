import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/icon.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/widget/action/dialog_item.dart';
import 'package:once_power/widget/action/input.dart';
import 'package:once_power/widget/action/item.dart';

/// 替换弹窗的前两行：匹配内容、修改内容。
///
/// 内容 / 位置那一组拆到了 [ReplaceContentPositionGroup]
/// （`replace_content_position.dart`），两边各自带一个 [SelectedBox]，
/// 所以这里只留自己的参数。
class ReplaceInputGroup extends StatelessWidget {
  const ReplaceInputGroup({
    super.key,
    required this.selected,
    required this.format,
    required this.match,
    required this.onMatchChanged,
    required this.regex,
    required this.onRegexPressed,
    required this.modify,
    required this.onModifyChanged,
    required this.extension,
    required this.onExtensionPressed,
  });

  final bool selected;

  /// 格式化模式：两个输入框问的是「名称长度」和「补全内容」，提示语要换。
  final bool format;
  final String match;
  final void Function(String) onMatchChanged;
  final bool regex;
  final void Function() onRegexPressed;
  final String modify;
  final void Function(String) onModifyChanged;
  final bool extension;
  final void Function() onExtensionPressed;

  @override
  Widget build(BuildContext context) {
    return SelectedBox(
      selected: selected,
      child: Column(
        crossAxisAlignment: .start,
        spacing: AppNumber.spaceMedium,
        children: [
          ActionItem(
            padding: .zero,
            icon: AppIcons.regex,
            tip: context.tr(AppL10n.regex),
            checked: regex,
            onIconPressed: onRegexPressed,
            child: EasyInput(
              hintText: context.tr(
                format ? AppL10n.formatLengthHint : AppL10n.match,
              ),
              value: match,
              onChanged: onMatchChanged,
            ),
          ),
          ActionItem(
            padding: .zero,
            icon: AppIcons.extension,
            tip: context.tr(AppL10n.extension),
            checked: extension,
            onIconPressed: onExtensionPressed,
            child: EasyInput(
              hintText: context.tr(
                format
                    ? AppL10n.formatFillHint
                    : regex
                    ? AppL10n.regexReplaceHint
                    : AppL10n.modify,
              ),
              value: modify,
              onChanged: onModifyChanged,
            ),
          ),
        ],
      ),
    );
  }
}
