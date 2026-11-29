import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/core/update/update.dart';
import 'package:once_power/enmu/sort.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/provider/switch.dart';

/// 手动改顺序之前，把「眼前看到的这张表」变成真实顺序，并切回默认排序。
///
/// 排序状态下 [sortListProvider] 只是副本：直接改底层既看不见效果，下次再按
/// 字段重排还会把手动结果冲掉。用户一旦动手排过序，意图就是「这就是我要的
/// 顺序」，所以从这一步起顺序归用户所有 —— 固化成默认顺序，排序按钮也回到
/// 默认项，不会再有人悄悄按名称重排一次。
///
/// 冻结之后 `defaultSort` 的顺序就是刚才屏幕上的顺序，拖动传进来的下标依然
/// 对得上，所以调用顺序必须是「先冻结、再按下标改」。
void freezeOrder(WidgetRef ref) {
  if (ref.read(currentSortProvider) == SortType.defaultSort) return;
  ref.read(fileListProvider.notifier).setList(ref.read(sortListProvider));
  ref.read(currentSortProvider.notifier).update(SortType.defaultSort);
}

/// 列表拖动排序：先冻结顺序，再把拖出来的新次序写回底层。
///
/// 不冻结就是「名称升序排着拖了一下，松手什么都没变」——拖拽算的是显示下标，
/// 写进的却是另一套顺序。
void reorderFiles(WidgetRef ref, List<int> oldIndices, List<int> newIndices) {
  freezeOrder(ref);
  ref.read(fileListProvider.notifier).reorder(oldIndices, newIndices);
  // 顺序决定分类序号、前后缀序号，排完必须重算一遍名字。
  requestUpdateName(ref);
}

/// 网格拖动排序：只有 [slots] 这些位置上的条目参与重排，其余保持原位。
///
/// [slots] 由调用方按**冻结前**的显示顺序算好（grid 只显示图片），冻结之后
/// 下标不变，可以直接用。
void reorderGridFiles(
  WidgetRef ref,
  List<int> slots,
  List<int> oldIndices,
  List<int> newIndices,
) {
  freezeOrder(ref);
  ref
      .read(fileListProvider.notifier)
      .reorderAtSlots(slots, oldIndices, newIndices);
  requestUpdateName(ref);
}
