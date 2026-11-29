import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/organize.dart';
import 'package:once_power/widget/base/button.dart';

class DeleteGroup extends ConsumerWidget {
  const DeleteGroup({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const .symmetric(horizontal: AppNumber.padding),
      child: Row(
        mainAxisAlignment: .spaceBetween,
        children: [
          DeleteButton(
            label: context.tr(AppL10n.deleteChecked),
            onPressed: () => deleteSelectedFiles(ref),
          ),
          DeleteButton(
            label: context.tr(AppL10n.deleteEmpty),
            onPressed: () => deleteEmptyFolders(ref),
          ),
        ],
      ),
    );
  }
}
