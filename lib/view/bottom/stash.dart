import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'package:once_power/constant/icon.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/provider/list.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:once_power/widget/base/popover.dart';
import 'package:once_power/widget/base/text.dart';

/// 顶部暂存角标：悬停列出暂存文件来自哪些文件夹。
///
/// 只显示目录名，不显示完整路径和文件名 —— 一眼能看出「放一边的是哪几处」，
/// 具体是哪些文件右键取出时再看。同一个目录只列一次。
class StashButton extends ConsumerWidget {
  const StashButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<FileInfo> stashList = ref.watch(stashListProvider);
    final ThemeData theme = Theme.of(context);
    final List<String> folders = <String>{
      for (final FileInfo file in stashList) p.basename(file.folder),
    }.toList();

    Widget child = BaseIcon(svg: AppIcons.box, size: 16.0);
    child = AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      transitionBuilder: (Widget child, Animation<double> animation) =>
          ScaleTransition(scale: animation, child: child),
      child: stashList.isNotEmpty
          ? Badge(
              key: const ValueKey('stashBadge'),
              label: BaseText(
                stashList.length.toString(),
                fontSize: 8.0,
                color: Colors.white,
              ),
              backgroundColor: theme.colorScheme.primary,
              child: child,
            )
          : child,
    );

    return EasyPopover(
      content: Material(
        color: theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(AppNumber.radius),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 240,
            maxHeight: 300,
            minHeight: AppNumber.widgetHeight,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final String folder in folders)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppNumber.paddingMedium,
                      vertical: 6.0,
                    ),
                    child: BaseText(folder, fontSize: 12),
                  ),
                if (folders.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppNumber.paddingMedium,
                      vertical: 6.0,
                    ),
                    child: BaseText(
                      context.tr(AppL10n.noStash),
                      fontSize: 12,
                      color: theme.hintColor,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      child: child,
    );
  }
}
