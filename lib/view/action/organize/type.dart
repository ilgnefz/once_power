import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/dialog.dart';
import 'package:once_power/enmu/organize.dart';
import 'package:once_power/provider/switch.dart';
import 'package:once_power/widget/base/button.dart';
import 'package:once_power/widget/base/checkbox.dart';

class TypeGroup extends StatelessWidget {
  const TypeGroup({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const .symmetric(horizontal: AppNumber.padding),
      child: Row(
        mainAxisAlignment: .spaceBetween,
        children: [
          EasyButton(
            onPressed: () => showOrganizeTypeView(context),
            label: context.tr(AppL10n.typeFolder),
          ),
          Consumer(
            builder: (context, ref, _) => EasyCheckbox(
              checked: ref.watch(currentOrganizeProvider).isType,
              label: context.tr(AppL10n.byType),
              onChanged: (value) {
                if (value == null) return;
                OrganizeMode mode = value ? .type : .normal;
                ref.read(currentOrganizeProvider.notifier).update(mode);
              },
            ),
          ),
        ],
      ),
    );
  }
}
