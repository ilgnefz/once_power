import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/select.dart';
import 'package:once_power/core/update/update.dart';
import 'package:once_power/enmu/app.dart';
import 'package:once_power/provider/csv.dart';
import 'package:once_power/provider/switch.dart';
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/widget/base/tab_bar.dart';

import 'advanced/advanced.dart';
import 'csv/csv.dart';
import 'date/date.dart';
import 'normal/normal.dart';
import 'organize/organize.dart';
import 'tv/tv.dart';

class ActionView extends ConsumerStatefulWidget {
  const ActionView({super.key});

  @override
  ConsumerState<ActionView> createState() => _ActionViewState();
}

class _ActionViewState extends ConsumerState<ActionView>
    with SingleTickerProviderStateMixin {
  /// 页签必须和 [currentModeProvider] 共用一个来源。
  ///
  /// 之前是 `DefaultTabController` 默认从第 0 页开始：重启后 provider 从存储
  /// 恢复成「保留」，而面板显示的是「替换」，于是填的是替换的参数、算出来的
  /// 却是保留的结果（反之亦然）。初始页也要取 provider 的当前值。
  late final TabController _tab = TabController(
    length: FunctionMode.values.length,
    vsync: this,
    initialIndex: ref.read(currentModeProvider).index,
  );

  @override
  void initState() {
    super.initState();
    _tab.addListener(_syncMode);
  }

  @override
  void dispose() {
    _tab
      ..removeListener(_syncMode)
      ..dispose();
    super.dispose();
  }

  /// 点页签、拖动 TabBarView、键盘切换都会走到这里，统一写回 provider。
  void _syncMode() {
    final FunctionMode mode = FunctionMode.values[_tab.index];
    if (ref.read(currentModeProvider) != mode) {
      ref.read(currentModeProvider.notifier).update(mode);
    }
  }

  @override
  Widget build(BuildContext context) {
    // 面板上任何影响重命名的参数变了就重算一次（内部有 100ms 防抖）。
    // 各个控件只管改自己的状态，不用再各自记得调一次重算 —— 旧版正是
    // 在每个回调里手写 Debounce，漏一个控件结果就刷不出来。
    ref.listen(renameParamsProvider, (_, _) => requestUpdateName(ref));
    // 模式被别处改掉（快捷键、恢复上次选择）时，页签跟着走，别让两边再分叉。
    ref.listen(currentModeProvider, (_, FunctionMode mode) {
      if (_tab.index != mode.index) _tab.animateTo(mode.index);
      // 整理模式只把内容区显示成列表（网格没有文件夹列），不改视图模式的
      // 选中状态；按钮也一直是可用的，切回其它模式原样恢复。
      if (mode.isOrganize) return;
      // 切到非整理页签时，网格视图下移除 grid 显示不了的文件
      // （对齐旧版 action.dart 的 `index != 3` 判断）。挂在这里而不是
      // onTap：点页签、拖页签、快捷键三条路径都会改到这个 provider。
      if (ref.read(isViewModeProvider)) {
        filterFilesForGrid(
          ProviderScope.containerOf(ref.context, listen: false),
        );
      }
    });
    // 上传 CSV 后整块替换左侧面板（不占用页签），对齐旧版 action.dart：
    // 数据一进来就显示映射表，退出按钮在面板顶部，清完数据自动切回这里。
    // 三者互斥由各按钮负责关掉别人，这里只按优先级选一块显示。
    if (ref.watch(cSVDataProvider).isNotEmpty) return const CSVView();
    // 影视模式、修改日期模式都是整块替换左侧面板（不占用页签）。
    // 影视优先：从影视模式退出来时，日期页如果还开着会原样回来。
    if (ref.watch(isTVModeProvider)) {
      return const SizedBox(width: AppNumber.actionWidth, child: TVAction());
    }
    if (ref.watch(isDateModeProvider)) return const DateView();
    Localizations.localeOf(context);
    return SizedBox(
      width: AppNumber.actionWidth,
      child: Column(
        children: [
          SizedBox(
            height: AppNumber.topHeight,
            child: EasyTabBar(
              controller: _tab,
              labels: FunctionMode.values.map((e) => e.label).toList(),
              onTap: (index) => ref
                  .read(currentModeProvider.notifier)
                  .update(FunctionMode.values[index]),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tab,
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
    );
  }
}
