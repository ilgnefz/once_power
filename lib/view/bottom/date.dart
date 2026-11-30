import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/constant/icon.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/core/notification.dart';
import 'package:once_power/provider/csv.dart';
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/widget/bottom/icon.dart';

class DateButton extends ConsumerWidget {
  const DateButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BottomClickIcon(
      tip: context.tr(AppL10n.modifyDate),
      svg: AppIcons.date,
      selected: ref.watch(isDateModeProvider),
      onPressed: () {
        // CSV 上传后不允许切到修改日期（对齐旧项目）。
        if (ref.read(cSVDataProvider).isNotEmpty) {
          showDateCsvWarningNotification();
          return;
        }
        ref.read(isDateModeProvider.notifier).toggle();
      },
    );
  }
}
