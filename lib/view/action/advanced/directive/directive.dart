import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/model/advance.dart';
import 'package:once_power/provider/advance.dart';

import 'empty.dart';
import 'item.dart';

/// 高级模式的菜单列表：顺序就是执行顺序，可拖动排序。
class DirectiveView extends ConsumerWidget {
  const DirectiveView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<AdvanceMenuModel> list = ref.watch(advanceMenuListProvider);
    if (list.isEmpty) return const DirectiveEmpty();
    return ReorderableListView.builder(
      itemCount: list.length,
      itemExtent: AppNumber.widgetHeight,
      buildDefaultDragHandles: false,
      padding: .symmetric(horizontal: AppNumber.spaceMedium),
      proxyDecorator: (Widget child, int index, Animation<double> animation) {
        return Material(
          color: Theme.of(context).colorScheme.surface,
          elevation: 2,
          borderRadius: BorderRadius.circular(AppNumber.radiusSmall),
          child: child,
        );
      },
      // onReorderItem 已经替我们算好「移走之后」的下标，不用再减一。
      onReorderItem: (int oldIndex, int newIndex) {
        final List<AdvanceMenuModel> next = List<AdvanceMenuModel>.of(list);
        next.insert(newIndex, next.removeAt(oldIndex));
        ref.read(advanceMenuListProvider.notifier).setList(next);
        // 顺序就是执行顺序，换了顺序结果就变了，不再等于原来那套预设。
        ref.read(currentPresetNameProvider.notifier).clear();
      },
      itemBuilder: (BuildContext context, int index) {
        final AdvanceMenuModel menu = list[index];
        return ReorderableDragStartListener(
          key: ValueKey<String>(menu.id),
          index: index,
          child: DirectiveItem(menu: menu),
        );
      },
    );
  }
}
