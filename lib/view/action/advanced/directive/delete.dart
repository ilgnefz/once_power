import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/enmu/delete.dart';
import 'package:once_power/enmu/file.dart';
import 'package:once_power/model/advance.dart';

import 'match_content.dart';
import 'sentence.dart';

/// 删除菜单的一句话描述：`删除` + 这一段。
class DeleteCard extends StatelessWidget {
  const DeleteCard({super.key, required this.menu});

  final AdvanceMenuDelete menu;

  @override
  Widget build(BuildContext context) {
    switch (menu.mode) {
      case DeleteMode.enter:
        return MatchContentCard(
          checked: menu.checked,
          value: menu.value,
          match: menu.match,
        );
      case DeleteMode.part:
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
        return DirectiveText(sentence);
      case DeleteMode.type:
        final List<DeleteType> types = menu.deleteTypes.toList()
          ..sort((DeleteType a, DeleteType b) => a.index.compareTo(b.index));
        final DirectiveSentence sentence = DirectiveSentence(
          context,
          checked: menu.checked,
        );
        if (types.isEmpty) {
          sentence.plain('—');
        } else if (types.length == DeleteType.values.length) {
          sentence.tr(AppL10n.directiveAll);
        } else {
          // 选了几类就把几类写出来，中间用「、」（英文是逗号）。
          final String delimiter = context.tr(AppL10n.advanceDelimiter);
          sentence.value(
            types.map((DeleteType type) => type.label).join(delimiter),
          );
        }
        return DirectiveText(sentence);
      case DeleteMode.extension:
        final DirectiveSentence sentence = DirectiveSentence(
          context,
          checked: menu.checked,
        );
        switch (menu.extensionType) {
          case DeleteExtensionType.all:
            sentence.tr(AppL10n.directiveAllExtension);
          case DeleteExtensionType.type:
            sentence.tr(
              AppL10n.directiveTypeExtension,
              args: <String, String>{'type': menu.fileType.label},
            );
          case DeleteExtensionType.input:
            sentence.tr(
              AppL10n.directiveInputExtension,
              args: <String, String>{'value': menu.extension},
            );
        }
        return DirectiveText(sentence);
    }
  }
}
