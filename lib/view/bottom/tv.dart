import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/icon.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/core/mode.dart';
import 'package:once_power/core/select.dart';
import 'package:once_power/core/thumbnail.dart';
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
          // 退出影视：新名要按普通模式的规则重算一遍。不然列表上留着的还是
          // 影视生成的名字，接着点重命名就按那套改了。
          updateName(ref);
          return;
        }
        // CSV 改名 / 修改文件日期和影视模式互斥：切过来先把那两种关掉。
        switchToTV(ref);
        ref.read(isTVModeProvider.notifier).update(true);
        // 影视只处理视频，非视频留在列表里会被顺手改名 —— 一进来就清出去。
        // 收容器而不是直接用 ref：扫描收尾那边也要走同一个函数（scan.dart）。
        final ProviderContainer container = ProviderScope.containerOf(
          ref.context,
          listen: false,
        );
        filterFilesForTV(container);
        // 列表模式不生成封面（扫描收尾只在网格 / 影视里生成），进来这次补上。
        requestThumbnails(container);
        // 进来必须重算，而且不能只在移走了文件时重算：全是视频的批次一个都
        // 不会被移走，那样就漏掉了 —— 普通模式（替换 / 保留规则）算出来的新名
        // 会留在列表上，明明还没获取影视资料，名字已经被改过一遍。
        updateName(ref);
      },
    );
  }
}
