import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/core/select.dart';
import 'package:once_power/core/thumbnail.dart';
import 'package:once_power/core/update/update.dart';
import 'package:once_power/enmu/app.dart';
import 'package:once_power/provider/switch.dart';
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/widget/bottom/icon.dart';

class ViewButton extends ConsumerWidget {
  const ViewButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BottomClickIcon(
      tip: context.tr(AppL10n.view),
      // svg: AppIcons.image,
      icon: CupertinoIcons.photo_fill,
      selected: ref.watch(isViewModeProvider),
      onPressed: () {
        ref.read(isViewModeProvider.notifier).toggle();
        // 切到网格视图就把 list 里 grid 显示不了的文件移除（对齐旧版
        // filterFile）：否则两个视图的内容对不上。整理模式不参与过滤，
        // 它只是把内容区显示成列表，视图模式本身照常记录。
        if (!ref.read(isViewModeProvider) ||
            ref.read(currentModeProvider).isOrganize) {
          return;
        }
        final ProviderContainer container = ProviderScope.containerOf(
          ref.context,
          listen: false,
        );
        final int removed = filterFilesForGrid(container);
        // 列表模式不生成封面（扫描收尾只在网格 / 影视里生成），进来这次补上。
        requestThumbnails(container);
        // 移除了文件，分类序号可能整体前移，重算一遍。
        if (removed > 0) updateName(ref);
      },
    );
  }
}
