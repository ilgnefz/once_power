import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/provider/undo.dart';

import 'csv.dart';
import 'date.dart';
import 'export.dart';
import 'flite.dart';
import 'notification.dart';
import 'progress.dart';
import 'save.dart';
import 'setting.dart';
import 'stash.dart';
import 'top.dart';
import 'tv.dart';
import 'undo.dart';
import 'view.dart';

class BottomView extends ConsumerWidget {
  const BottomView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ThemeData theme = Theme.of(context);
    final bool transparent = theme.brightness == Brightness.light
        ? ref.watch(isLightTransparentProvider)
        : ref.watch(isDarkTransparentProvider);
    // 撤销记录为空时整块不插入：Row 的 spacing 会为隐藏的占位也留一格
    // 空隙，光让按钮自己缩成 0 宽不够。
    final bool canUndo = ref.watch(originPathsProvider).isNotEmpty;
    return Container(
      height: AppNumber.bottomBarHeight,
      padding: EdgeInsets.only(
        left: AppNumber.paddingMedium,
        right: AppNumber.padding,
      ),
      decoration: BoxDecoration(
        border: transparent
            ? null
            : Border(top: BorderSide(width: 1, color: theme.dividerColor)),
      ),
      child: Row(
        spacing: AppNumber.spaceSmall,
        children: <Widget>[
          const SaveButton(),
          const ViewButton(),
          const TvButton(),
          const CSVButton(),
          const DateButton(),
          const ExportButton(),
          const SettingButton(),
          if (canUndo) const UndoButton(),
          const Spacer(),
          const ListTopButton(),
          const SizedBox(width: AppNumber.spaceSmall),
          const ProgressButton(),
          const SizedBox(width: AppNumber.spaceMedium),
          const TopStash(),
          // const SizedBox(width: AppNumber.spaceSmall),
          // const FliteList(),
          const SizedBox.shrink(),
          const NotificationButton(),
        ],
      ),
    );
  }
}
