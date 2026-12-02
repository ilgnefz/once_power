import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/icon.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/core/mode.dart';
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
        if (ref.read(isDateModeProvider)) {
          ref.read(isDateModeProvider.notifier).update(false);
          return;
        }
        // CSV 改名 / 影视模式和修改日期互斥：切过来先把那两种关掉。
        // 以前是「CSV 已上传就弹提示挡住」，但 CSV 没有退出入口，挡一次就
        // 再也进不来，所以改成主动关掉 CSV。
        switchToDate(ref);
        ref.read(isDateModeProvider.notifier).update(true);
      },
    );
  }
}
