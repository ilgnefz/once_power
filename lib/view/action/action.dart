import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/update/update.dart';
import 'package:once_power/enmu/app.dart';
import 'package:once_power/provider/switch.dart';
import 'package:once_power/widget/base/tab_bar.dart';

import 'advanced/advanced.dart';
import 'normal/normal.dart';
import 'organize/organize.dart';

class ActionView extends ConsumerWidget {
  const ActionView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 面板上任何影响重命名的参数变了就重算一次（内部有 100ms 防抖）。
    // 各个控件只管改自己的状态，不用再各自记得调一次重算 —— 旧版正是
    // 在每个回调里手写 Debounce，漏一个控件结果就刷不出来。
    ref.listen(renameParamsProvider, (_, _) => requestUpdateName(ref));
    Localizations.localeOf(context);
    return SizedBox(
      width: AppNumber.actionWidth,
      child: DefaultTabController(
        length: FunctionMode.values.length,
        child: Column(
          children: [
            SizedBox(
              height: AppNumber.topHeight,
              child: EasyTabBar(
                labels: FunctionMode.values.map((e) => e.label).toList(),
                onTap: (index) => ref
                    .read(currentModeProvider.notifier)
                    .update(FunctionMode.values[index]),
              ),
            ),
            Expanded(
              child: TabBarView(
                children: const [
                  ActionNormal(true),
                  ActionNormal(false),
                  AdvancedView(),
                  OrganizeView(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
