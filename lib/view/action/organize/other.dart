import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/enmu/organize.dart';
import 'package:once_power/provider/switch.dart';
import 'package:once_power/widget/base/checkbox.dart';

class OtherGroup extends ConsumerWidget {
  const OtherGroup({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const .only(
        left: AppNumber.paddingSmall + 2,
        right: AppNumber.padding,
      ),
      child: Row(
        mainAxisAlignment: .spaceBetween,
        children: [
          EasyCheckbox(
            checked: ref.watch(currentOrganizeProvider).isTop,
            label: context.tr(AppL10n.topFolder),
            onChanged: (value) {
              if (value == null) return;
              OrganizeMode mode = value ? .top : .normal;
              ref.read(currentOrganizeProvider.notifier).update(mode);
            },
          ),
          EasyCheckbox(
            checked: ref.watch(currentOrganizeProvider).isDate,
            label: context.tr(AppL10n.byDate),
            onChanged: (value) {
              if (value == null) return;
              OrganizeMode mode = value ? .date : .normal;
              ref.read(currentOrganizeProvider.notifier).update(mode);
            },
          ),
        ],
      ),
    );
  }
}
