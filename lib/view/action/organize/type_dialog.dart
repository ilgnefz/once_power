import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/icon.dart';
import 'package:once_power/constant/key.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/enmu/file.dart';
import 'package:once_power/widget/action/input.dart';
import 'package:once_power/widget/base/dialog.dart';
import 'package:once_power/widget/base/text.dart';

class OrganizeTypeDialog extends StatefulWidget {
  const OrganizeTypeDialog({super.key});

  @override
  State<OrganizeTypeDialog> createState() => _OrganizeTypeDialogState();
}

class _OrganizeTypeDialogState extends State<OrganizeTypeDialog> {
  List<String> keys = [
    AppKeys.image,
    AppKeys.video,
    AppKeys.document,
    AppKeys.audio,
    AppKeys.folder,
    AppKeys.archive,
    AppKeys.other,
  ];

  @override
  Widget build(BuildContext context) {
    return EasyDialog(
      title: context.tr(AppL10n.typeFolder),
      padding: const .symmetric(horizontal: AppNumber.padding),
      onSave: () {},
      child: Column(
        spacing: AppNumber.spaceMedium,
        children: FileType.values.map((e) {
          return Row(
            spacing: AppNumber.spaceSmall,
            children: [
              SizedBox(
                width: 56,
                child: BaseText('${e.label}:', textAlign: .end),
              ),
              Expanded(
                child: EasyInput(
                  hintText: context.tr(AppL10n.target),
                  onChanged: (value) {},
                  suffixIcon: AppIcons.folder,
                  onSuffixPressed: () {},
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}
