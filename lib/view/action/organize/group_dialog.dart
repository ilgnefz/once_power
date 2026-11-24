import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/widget/base/dialog.dart';

class OrganizeGroupDialog extends StatelessWidget {
  const OrganizeGroupDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return EasyDialog(
      title: context.tr(AppL10n.groupFolder),
      padding: const .symmetric(horizontal: AppNumber.padding),
      onSave: () {},
      child: Column(children: []),
    );
  }
}
