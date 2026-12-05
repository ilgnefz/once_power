import 'package:flutter_drag_expansion/flutter_drag_expansion.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/view/content/grid/item.dart';
import 'package:once_power/view/content/list/item.dart';
import 'package:once_power/widget/content/selected.dart';

/// 影视视图里的一格。
///
/// 内容和普通视图完全一样（列表 / 网格条目原样复用），这里只补两件事：
///
/// - 选中样式：拖动组件只告诉我们「选中了、序号是几」，底色 / 角标还是
///   `SelectedItem` 那套，和列表、网格保持一致；
/// - 右键菜单：普通视图由 `MultiSelectReorder` 统一接 `onSecondaryTap`，影视
///   视图用的是 `DragExpansionList`，没有那层，只能在这一格自己挂手势。
class TvItem extends ConsumerWidget {
  const TvItem({
    super.key,
    required this.file,
    required this.selection,
    required this.isGrid,
    required this.onSecondaryTap,
  });

  final FileInfo file;
  final DragExpansionFileSelection selection;
  final bool isGrid;

  /// 右键（按下）时把屏幕坐标交回去；上层拿着它去开菜单。
  final void Function(Offset globalPosition) onSecondaryTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Widget content = isGrid
        ? ContentGridItem(file: file)
        : ContentListItem(file: file);
    final Widget item = selection.selected
        ? SelectedItem(
            index: selection.index,
            // 普通视图由 `MultiSelectReorder` 把整条裁成圆角，这里没有那层：
            // 列表要自己给底色圆角，否则选中就是一条直角色块。网格格子铺满
            // 整个单元、裁圆角会切到缩略图，保持直角（和普通网格一致）。
            borderRadius: isGrid
                ? null
                : BorderRadius.circular(AppNumber.radius),
            child: content,
          )
        : content;
    return GestureDetector(
      // 只接右键：左键交给拖动 / 点选那套手势，别在这里抢。
      onSecondaryTapDown: (details) => onSecondaryTap(details.globalPosition),
      child: item,
    );
  }
}
