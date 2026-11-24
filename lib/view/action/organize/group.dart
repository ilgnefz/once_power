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

class GroupGroup extends StatelessWidget {
  const GroupGroup({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const .symmetric(horizontal: AppNumber.padding),
      child: Row(
        mainAxisAlignment: .spaceBetween,
        children: [
          EasyButton(
            onPressed: () => showOrganizeGroupView(context),
            label: context.tr(AppL10n.groupFolder),
          ),
          Consumer(
            builder: (context, ref, _) => EasyCheckbox(
              checked: ref.watch(currentOrganizeProvider).isGroup,
              label: context.tr(AppL10n.byGroup),
              onChanged: (value) {
                if (value == null) return;
                OrganizeMode mode = value ? .group : .normal;
                ref.read(currentOrganizeProvider.notifier).update(mode);
              },
            ),
          ),
        ],
      ),
    );
  }
}
