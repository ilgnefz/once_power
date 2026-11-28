import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/provider/advance.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:once_power/widget/base/text.dart';

class AdvancedTop extends ConsumerWidget {
  const AdvancedTop({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final int count = ref.watch(
      advanceMenuListProvider.select((list) => list.length),
    );
    final String preset = ref.watch(currentPresetNameProvider);
    // 套用预设后带上名字，一眼看出现在跑的是哪一套。
    final String title = context.tr(
      AppL10n.presetTotal,
      namedArgs: {'count': '$count'},
    );
    return Container(
      height: AppNumber.widgetHeight,
      padding: EdgeInsets.symmetric(horizontal: AppNumber.padding),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // 名字太长被截断时，悬停能看全。
          Expanded(
            child: OverflowText(
              preset.isEmpty ? title : '$title - $preset',
              fontSize: 13,
              color: Colors.grey,
            ),
          ),
          if (count > 0 || preset.isNotEmpty)
            ClickIcon(
              size: 20,
              iconSize: 16,
              icon: Icons.delete_outline_rounded,
              color: Colors.grey,
              // 清空后重算由 renameParamsProvider 的监听自动触发。
              onPressed: () {
                ref.read(advanceMenuListProvider.notifier).setList(const []);
                ref.read(currentPresetNameProvider.notifier).clear();
              },
            ),
        ],
      ),
    );
  }
}
