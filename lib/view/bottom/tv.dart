import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/icon.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/core/mode.dart';
import 'package:once_power/core/select.dart';
import 'package:once_power/core/update/update.dart';
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/widget/bottom/icon.dart';

class TvButton extends ConsumerWidget {
  const TvButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BottomClickIcon(
      tip: context.tr(AppL10n.tv),
      svg: AppIcons.video,
      selected: ref.watch(isTVModeProvider),
      onPressed: () {
        if (ref.read(isTVModeProvider)) {
          ref.read(isTVModeProvider.notifier).update(false);
          return;
        }
        // CSV 改名 / 修改文件日期和影视模式互斥：切过来先把那两种关掉。
        switchToTV(ref);
        ref.read(isTVModeProvider.notifier).update(true);
        // 影视只处理视频，非视频留在列表里会被顺手改名 —— 一进来就清出去。
        // 收容器而不是直接用 ref：扫描收尾那边也要走同一个函数（scan.dart）。
        final int removed = filterFilesForTV(
          ProviderScope.containerOf(ref.context, listen: false),
        );
        // 移走了文件，分类序号会整体前移，重算一遍。
        if (removed > 0) updateName(ref);
      },
    );
  }
}
