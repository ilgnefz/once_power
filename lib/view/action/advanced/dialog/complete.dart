import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/model/advance.dart';
import 'package:once_power/provider/advance.dart';
import 'package:once_power/src/rust/api/simple.dart';

/// 三个弹窗「确认」按钮共用的一段：把填好的内容写进菜单列表。
///
/// [previous] 只有「从列表点进来编辑」时才有值：
/// - 为空：新增一条。弹窗会挡住后面的列表，用户确认后看不到结果，把再次
///   确认当成「再添一条」比悄悄改上一条更符合预期；
/// - 不为空：改这一条。
///
/// 返回值是本次的 id。
String completeAdvanceMenu(
  WidgetRef ref, {
  required String? previous,
  required AdvanceMenuModel Function(String id) build,
}) {
  final bool exists = previous != null;
  final String id = previous ?? generateId();
  final AdvanceMenuModel menu = build(id);
  final AdvanceMenuList menus = ref.read(advanceMenuListProvider.notifier);
  if (exists) {
    menus.update(menu);
  } else {
    menus.add(menu);
  }
  // 改过菜单就和原来那套预设不一样了，标题里的预设名不能再留着。
  ref.read(currentPresetNameProvider.notifier).clear();
  return id;
}
