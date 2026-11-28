import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/enmu/replace.dart';
import 'package:once_power/model/advance.dart';

import 'match_content.dart';
import 'sentence.dart';

/// 替换菜单的一句话描述：`替换` + 这一段。
class ReplaceCard extends StatelessWidget {
  const ReplaceCard({super.key, required this.menu});

  final AdvanceMenuReplace menu;

  @override
  Widget build(BuildContext context) {
    switch (menu.mode) {
      case ReplaceMode.enter:
        return MatchContentCard(
          checked: menu.checked,
          value: menu.matchText,
          match: menu.match,
          tail: (DirectiveSentence sentence) =>
              _with(sentence, menu.modifyText),
        );
      case ReplaceMode.part:
        final DirectiveSentence sentence = DirectiveSentence(
          context,
          checked: menu.checked,
        );
        sentence.tr(
          AppL10n.directiveFrom,
          args: <String, String>{
            'start': '${menu.start}',
            'count': '${menu.length}',
          },
        );
        _with(sentence, menu.modifyText);
        return DirectiveText(sentence);
      case ReplaceMode.format:
        final DirectiveSentence sentence = DirectiveSentence(
          context,
          checked: menu.checked,
        );
        // 格式化时第一个输入框填的是「名称长度」，填了非数字就按它的字符数算
        // （旧版行为，输入「abc」等价于长度 3）。
        final String raw = menu.matchText;
        final int length = int.tryParse(raw) ?? raw.length;
        sentence.tr(
          AppL10n.directiveFormat,
          args: <String, String>{
            'length': '$length',
            'fill': menu.modifyText,
            'position': menu.fillPosition.label,
          },
        );
        return DirectiveText(sentence);
      case ReplaceMode.convert:
        final DirectiveSentence sentence = DirectiveSentence(
          context,
          checked: menu.checked,
        );
        sentence.tr(
          AppL10n.directiveConvert,
          args: <String, String>{'type': menu.convertType.label},
        );
        return DirectiveText(sentence);
      case ReplaceMode.swap:
        final DirectiveSentence sentence = DirectiveSentence(
          context,
          checked: menu.checked,
        );
        if (menu.swap.type.isReverse) {
          sentence.tr(AppL10n.directiveReverse);
        } else {
          sentence.tr(
            AppL10n.directiveSwap,
            args: <String, String>{
              'index': '${menu.swap.index}',
              'separator': menu.swap.separator,
            },
          );
        }
        return DirectiveText(sentence);
      case ReplaceMode.inserter:
        final DirectiveSentence sentence = DirectiveSentence(
          context,
          checked: menu.checked,
        );
        sentence.tr(
          AppL10n.directiveSeparator,
          args: <String, String>{'value': menu.wordSpacing},
        );
        return DirectiveText(sentence);
    }
  }

  /// 「为 "…"」：替换后的内容。
  void _with(DirectiveSentence sentence, String value) {
    sentence.plain(' ');
    sentence.tr(AppL10n.directiveWith, args: <String, String>{'value': value});
  }
}
