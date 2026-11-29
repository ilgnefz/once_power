import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/provider/undo.dart';
import 'package:once_power/view/bottom/csv.dart';
import 'package:once_power/view/bottom/export.dart';
import 'package:once_power/view/bottom/progress.dart';
import 'package:once_power/view/bottom/setting.dart';
import 'package:once_power/view/bottom/top.dart';
import 'package:once_power/view/bottom/view.dart';

import 'date.dart';
import 'notification.dart';
import 'save.dart';
import 'tv.dart';
import 'undo.dart';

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
          const SizedBox(width: AppNumber.spaceSmall),
          const NotificationButton(),
        ],
      ),
    );
  }
}
