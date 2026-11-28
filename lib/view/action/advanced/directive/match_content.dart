import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/enmu/advance.dart';
import 'package:once_power/model/advance.dart';

import 'sentence.dart';

/// 「第 N 个 / 最后 1 个 / 全部 "匹配内容" [前|后 N 位]」这一段。
///
/// 删除和替换的「输入」模式共用；替换在后面接 `为 "…"`，用 [tail] 拼。
class MatchContentCard extends StatelessWidget {
  const MatchContentCard({
    super.key,
    required this.checked,
    required this.value,
    required this.match,
    this.tail,
  });

  final bool checked;

  /// 匹配文本。
  final String value;
  final AdvanceMatch match;

  /// 匹配段落之后追加的内容（替换的「为 …」）。
  final void Function(DirectiveSentence sentence)? tail;

  @override
  Widget build(BuildContext context) {
    final DirectiveSentence sentence = DirectiveSentence(
      context,
      checked: checked,
    );
    switch (match.content) {
      case MatchContent.number:
        sentence.tr(
          AppL10n.directiveNumber,
          args: <String, String>{'index': '${match.contentIndex}'},
        );
      case MatchContent.last:
        sentence.tr(AppL10n.directiveLast);
      case MatchContent.all:
        sentence.tr(AppL10n.directiveAll);
    }
    sentence.plain(' ');
    sentence.value('"$value"');
    // 「自身」时没有前后 N 位这一段。
    if (!match.position.isSelf) {
      sentence.plain(' ');
      sentence.tr(
        match.position.isFront
            ? AppL10n.directiveBefore
            : AppL10n.directiveAfter,
        args: <String, String>{
          'count':
              '${match.position.isFront ? match.frontIndex : match.behindIndex}',
        },
      );
    }
    tail?.call(sentence);
    return DirectiveText(sentence);
  }
}
