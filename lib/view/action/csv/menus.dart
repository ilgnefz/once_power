import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/update/csv.dart';
import 'package:once_power/provider/csv.dart';
import 'package:once_power/widget/base/checkbox.dart';

/// CSV 页两个开关：删扩展 / 匹配扩展。改完立即重算文件名。
class MenuGroup extends ConsumerWidget {
  const MenuGroup({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.only(
        left: AppNumber.paddingMedium,
        right: AppNumber.padding,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          EasyCheckbox(
            checked: ref.watch(deleteExtensionProvider),
            label: context.tr(AppL10n.csvDelete),
            onChanged: (_) {
              ref.read(deleteExtensionProvider.notifier).toggle();
              cSVUpdateName(ref);
            },
          ),
          EasyCheckbox(
            checked: ref.watch(matchExtensionProvider),
            label: context.tr(AppL10n.csvMatch),
            onChanged: (_) {
              ref.read(matchExtensionProvider.notifier).toggle();
              cSVUpdateName(ref);
            },
          ),
        ],
      ),
    );
  }
}
