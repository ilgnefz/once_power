import 'package:flutter_multi_select_reorder/flutter_multi_select_reorder.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/model/advance.dart';
import 'package:once_power/provider/advance.dart';

import 'empty.dart';
import 'item.dart';
import 'menu.dart';

/// 高级模式的菜单列表：顺序就是执行顺序，可拖动排序。
///
/// 多选 / 拖动 / 右键都交给 [MultiSelectReorder]：它按 `itemId`（这里是菜单
/// 的 id）记选中，所以增删之后选中不会跳到别的条目上；拖动时整组一起搬，
/// 松手回传一一对应的新旧下标，直接交给 provider 重排。
class DirectiveView extends ConsumerStatefulWidget {
  const DirectiveView({super.key});

  @override
  ConsumerState<DirectiveView> createState() => _DirectiveViewState();
}

class _DirectiveViewState extends ConsumerState<DirectiveView> {
  /// 选中状态不放 provider：它只服务于这一个列表，页面关掉就该没了。
  final MultiSelectController _selection = MultiSelectController();

  @override
  void dispose() {
    _selection.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<AdvanceMenuModel> list = ref.watch(advanceMenuListProvider);
    if (list.isEmpty) return const DirectiveEmpty();
    final Color hoverColor = Theme.of(context).hoverColor;
    return MultiSelectReorder.list(
      controller: _selection,
      itemCount: list.length,
      itemExtent: AppNumber.widgetHeight,
      padding: .symmetric(horizontal: AppNumber.spaceMedium),
      itemId: (int index) => list[index].id,
      itemKeyBuilder: (int index) => ValueKey<String>(list[index].id),
      // 选中的那一批垫一层底色，和文件列表的选中观感对齐。
      style: MultiSelectStyle(
        borderRadius: .circular(AppNumber.radiusSmall),
        mouseCursor: SystemMouseCursors.click,
        selectedBuilder: (
          Widget child,
          int index,
          int selectedIndex,
          int selectedCount,
        ) => ColoredBox(color: hoverColor, child: child),
        // 拖动时不留空位，和文件列表一致：原来的行既不高亮也不占位。
        placeholderColor: Colors.transparent,
        placeholderBuilder: (_) => const SizedBox.shrink(),
      ),
      proxyDecorator: (Widget child, int index, Animation<double> animation) {
        return Material(
          color: Theme.of(context).colorScheme.surface,
          elevation: 2,
          borderRadius: BorderRadius.circular(AppNumber.radiusSmall),
          child: child,
        );
      },
      itemBuilder: (BuildContext context, int index, bool selected) =>
          DirectiveItem(menu: list[index]),
      onSecondaryTap: (int index, Offset position) =>
          showDirectiveMenu(context, ref, _selection, position, list[index]),
      onReorder: (List<int> oldIndices, List<int> newIndices) {
        ref
            .read(advanceMenuListProvider.notifier)
            .reorder(oldIndices, newIndices);
        // 顺序就是执行顺序，换了顺序结果就变了，不再等于原来那套预设。
        clearDirectivePreset(ref);
      },
    );
  }
}
