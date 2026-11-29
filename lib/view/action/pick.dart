import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/rename.dart';
import 'package:once_power/widget/base/button.dart';
import 'package:once_power/widget/base/text.dart';

class PickerGroup extends StatelessWidget {
  const PickerGroup({super.key, this.isOrganize = false});

  final bool isOrganize;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: .symmetric(horizontal: AppNumber.padding),
      child: Row(
        children: [
          EasyButton(label: context.tr(AppL10n.addFile), onPressed: () {}),
          const SizedBox(width: AppNumber.paddingSmall),
          EasyButton(label: context.tr(AppL10n.selectFolder), onPressed: () {}),
          const Spacer(),
          Consumer(
            builder: (_, ref, _) => ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                enabledMouseCursor: SystemMouseCursors.click,
              ),
              onPressed: () => rename(ref),
              child: BaseText(
                context.tr(isOrganize ? AppL10n.applyOrganize : AppL10n.apply),
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
