import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/enmu/add.dart';
import 'package:once_power/enmu/date.dart';
import 'package:once_power/model/advance.dart';

import 'sentence.dart';

/// 添加菜单的一句话描述：`添加` + 内容 + 位置。
///
/// 位置对每一种添加来源都生效，所以先拼「加什么」，再统一拼「加到哪」。
class AddCard extends StatelessWidget {
  const AddCard({super.key, required this.menu});

  final AdvanceMenuAdd menu;

  @override
  Widget build(BuildContext context) {
    final DirectiveSentence sentence = DirectiveSentence(
      context,
      checked: menu.checked,
    );
    switch (menu.mode) {
      case AddMode.enter:
        sentence.value('"${menu.value}"');
      case AddMode.indexes:
        sentence.tr(
          AppL10n.directiveSequence,
          args: <String, String>{
            'start': '${menu.index.start}',
            'count': '${menu.index.width}',
          },
        );
      case AddMode.date:
        sentence.value(menu.date.type.label);
      case AddMode.meta:
        sentence.value(menu.meta.type.label);
      case AddMode.random:
      case AddMode.folder:
      case AddMode.width:
      case AddMode.height:
      case AddMode.extension:
      case AddMode.group:
        sentence.value(menu.mode.label);
    }
    sentence.plain(' ');
    switch (menu.position) {
      case AddPosition.front:
        sentence.tr(
          AppL10n.directiveToFront,
          args: <String, String>{'index': '${menu.positionIndex}'},
        );
      case AddPosition.behind:
        sentence.tr(
          AppL10n.directiveToBehind,
          args: <String, String>{'index': '${menu.positionIndex}'},
        );
      case AddPosition.end:
        sentence.tr(AppL10n.directiveToEnd);
      case AddPosition.interval:
        sentence.tr(
          AppL10n.directiveInterval,
          args: <String, String>{'index': '${menu.positionIndex}'},
        );
    }
    return DirectiveText(sentence);
  }
}
