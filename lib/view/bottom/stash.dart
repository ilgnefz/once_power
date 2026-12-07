import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'package:once_power/constant/icon.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/model/file.dart';
import 'package:once_power/provider/list.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:once_power/widget/base/popover.dart';
import 'package:once_power/widget/base/text.dart';

/// 顶部暂存角标：悬停列出暂存区里的文件。
///
/// 主行是文件名，下面一行小字标出所在目录 —— 只看目录的话，同一目录暂存
/// 多少张都只显示一行，看不出「放一边的到底是哪些」。
class StashButton extends ConsumerWidget {
  const StashButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<FileInfo> stashList = ref.watch(stashListProvider);
    final ThemeData theme = Theme.of(context);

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
                for (final FileInfo file in stashList)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppNumber.paddingMedium,
                      vertical: 4.0,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BaseText(file.fullNewName, fontSize: 12),
                        const SizedBox(height: 2.0),
                        BaseText(
                          p.basename(file.folder),
                          fontSize: 10,
                          color: theme.hintColor,
                        ),
                      ],
                    ),
                  ),
                if (stashList.isEmpty)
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
