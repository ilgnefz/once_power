import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_calendar/flutter_calendar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/icon.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/core/format.dart';
import 'package:once_power/provider/input.dart';
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/widget/action/input.dart';
import 'package:once_power/widget/action/item.dart';

class ModifyInput extends ConsumerWidget {
  const ModifyInput({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ActionItem(
      tip: context.tr(AppL10n.ignore),
      icon: AppIcons.cases,
      checked: ref.watch(isIgnoreCaseProvider),
      onIconPressed: ref.read(isIgnoreCaseProvider.notifier).toggle,
      child: EasyInput(
        hintText: context.tr(AppL10n.modify),
        value: ref.watch(modifyProvider),
        onChanged: ref.read(modifyProvider.notifier).update,
        suffixIcon: AppIcons.today,
        suffixTip: context.tr(AppL10n.today),
        onSuffixPressed: () {
          ref
              .read(modifyProvider.notifier)
              .update(formatModifyDate(DateTime.now()));
        },
        onSuffixLongPressed: () async {
          // 弹窗要等用户点，await 之后再碰 ref 时这个 widget 可能已经销毁了；
          // 先把 notifier 取到手里，回来只调它的 update。
          final Modify modify = ref.read(modifyProvider.notifier);
          final DateTime? picked = await showCalendarDatePicker(
            context,
            selectedDate: DateTime.now(),
          );
          if (picked == null) return;
          modify.update(formatModifyDate(picked));
        },
      ),
    );
  }
}
