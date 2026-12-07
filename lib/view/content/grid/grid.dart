import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_multi_select_reorder/flutter_multi_select_reorder.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/context_menu.dart';
import 'package:once_power/core/dialog.dart';
import 'package:once_power/core/sort.dart';
import 'package:once_power/model/file.dart';
import 'package:once_power/provider/controller.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/provider/value.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/widget/content/selected.dart';

import 'item.dart';

class ContentGridView extends ConsumerWidget {
  const ContentGridView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // grid 只显示图片和视频，是 sortListProvider 的子集；下标与 list 不再对齐，
    // 所以必须给组件传稳定 id（file.id），选中才能跨视图保留。
    final List<FileInfo> all = ref.watch(sortListProvider);
    final List<FileInfo> files = all
        .where((FileInfo f) => f.inGridView)
        .toList();
    final double cellWidth = ref.watch(viewImageWidthProvider).toDouble();
    return MultiSelectReorder.grid(
      controller: ref.watch(selectionControllerProvider),
      scrollController: ref.watch(contentScrollProvider).grid,
      padding: .only(right: AppNumber.padding),
      itemCount: files.length,
      maxCellWidth: cellWidth,
      // 别传 mainAxisExtent：它是「单格高度」的绝对值，而这里只有最大宽度，
      // 真正的格子宽度要等布局把剩余宽度平分完才知道（只会比它小）。用固定
      // 高度算出来就不是 5/6 了 —— 让组件按实际宽度换算，才和旧版
      // ReorderableGridView 的 childAspectRatio: 5 / 6 一致。
      aspectRatio: 5 / 6,
      mainAxisSpacing: 4,
      crossAxisSpacing: 4,
      onDoubleTap: (int i) => showPreviewView(context, files[i].path),
      // 右键哪一格就用哪一格的菜单（同 list：按当前文件生成条目）。
      onSecondaryTap: (int index, Offset globalPosition) =>
          showRightContextMenu(context, ref, globalPosition, index, files),
      itemKeyBuilder: (index) => ValueKey<String>(files[index].id),
      itemId: (index) => files[index].id,
      itemBuilder: (_, int index, bool _) =>
          ContentGridItem(file: files[index]),
      onReorder: (List<int> oldIndices, List<int> newIndices) {
        // 组件回传的是**过滤后**的下标。只重排图片/视频占的那些全量槽位，
        // 其它项留在原位。slots 按冻结前的显示顺序算，冻结不改下标。
        final List<int> slots = <int>[
          for (int i = 0; i < all.length; i++)
            if (all[i].inGridView) i,
        ];
        reorderGridFiles(ref, slots, oldIndices, newIndices);
      },
      style: MultiSelectStyle(
        doubleTapMode: MultiSelectDoubleTapMode.selectOnly,
        mouseCursor: SystemMouseCursors.click,
        // 格子内容铺满整个单元，圆角会把缩略图四角切掉，选中底色也跟着变形，
        // 所以条目本身不裁圆角（传 null；传 `BorderRadius.zero` 会把下面的
        // `feedbackBorderRadius` 一起顶掉——组件是「非空就优先用条目圆角」）。
        // 圆角只给拖动浮层和落点占位，用 `feedbackBorderRadius` 单独管。
        feedbackBorderRadius: AppNumber.radius,
        selectedBuilder: (child, index, selectedIndex, selectedCount) =>
            SelectedItem(
              index: selectedCount > 1 ? selectedIndex : null,
              child: child,
            ),
        placeholderColor: Colors.transparent,
        placeholderBuilder: (_) => const SizedBox.shrink(),
      ),
    );
  }
}
