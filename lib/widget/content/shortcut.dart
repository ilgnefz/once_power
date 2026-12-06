import 'package:flutter/services.dart';
import 'package:flutter_multi_select_reorder/flutter_multi_select_reorder.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/core/select.dart';
import 'package:once_power/core/stash.dart';
import 'package:once_power/provider/controller.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/src/rust/api/model.dart';

/// 内容区的快捷键，就是「设置 → 快捷键」里列的那几条。
///
/// 作用范围是这一支焦点子树：在内容区里按键才生效。焦点跑到上面的输入框
/// 时（正在改名匹配、填筛选条件），这里的快捷键不抢 —— 那边按 Ctrl+A 应该
/// 是选中输入框里的文字，而不是把整张表全选。
///
/// 方向键在**当前显示的列表**里移动选中：没有选中时上键落在最后一条、下键
/// 落在第一条，到头折回另一端，和旧版一致。
class ContentShortcut extends ConsumerStatefulWidget {
  const ContentShortcut({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ContentShortcut> createState() => _ContentShortcutState();
}

class _ContentShortcutState extends ConsumerState<ContentShortcut> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'content-shortcut');

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _focusNode,
      // 启动时内容区就拿着焦点，不用先点一下才能用快捷键。
      autofocus: true,
      onKeyEvent: _onKey,
      // 点过输入框再点回列表 / 网格，把焦点收回来，快捷键接着能用。
      // 点击内容区不会误伤输入框：那时焦点本来就不在这一支上。
      child: Listener(
        onPointerDown: (PointerDownEvent event) => _focusNode.requestFocus(),
        child: widget.child,
      ),
    );
  }

  static bool _has(
    Set<LogicalKeyboardKey> pressed,
    LogicalKeyboardKey left,
    LogicalKeyboardKey right,
  ) => pressed.contains(left) || pressed.contains(right);

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final Set<LogicalKeyboardKey> pressed =
        HardwareKeyboard.instance.logicalKeysPressed;
    final bool ctrl = _has(
      pressed,
      LogicalKeyboardKey.controlLeft,
      LogicalKeyboardKey.controlRight,
    );
    // Alt / Meta 组合留给系统（Alt+Tab、Win+方向），不在这里拦。
    final bool alt = _has(
      pressed,
      LogicalKeyboardKey.altLeft,
      LogicalKeyboardKey.altRight,
    );
    final bool meta = _has(
      pressed,
      LogicalKeyboardKey.metaLeft,
      LogicalKeyboardKey.metaRight,
    );
    if (alt || meta) return KeyEventResult.ignored;

    // 影视模式的分组列表不走选中控制器，这里留下的 id 可能是切模式之前那批，
    // 拿它去删除 / 暂存会动到不相干的文件。
    if (ref.read(isTVModeProvider)) return KeyEventResult.ignored;

    final List<FileInfo> files = ref.read(sortListProvider);
    final MultiSelectController selection = ref.read(
      selectionControllerProvider,
    );
    // controller 里可能留着当前视图看不见的 id（网格只显示图片），删除 / 暂存
    // 这类按 id 动手的动作照旧带上它们 —— 和右键菜单一个口径。
    final List<String> selected = selection.selectedIds
        .whereType<String>()
        .toList(growable: false);

    switch (event.logicalKey) {
      case LogicalKeyboardKey.keyA when ctrl:
        // 只选当前视图里的条目：网格模式下把看不见的音频、文档也选上，
        // 底部「已选 N」会和屏幕上的东西对不上。
        selection.selectAll();
      case LogicalKeyboardKey.keyD when ctrl:
        selection.clear();
      case LogicalKeyboardKey.keyS when ctrl:
        _toggleChecked(selected);
      case LogicalKeyboardKey.keyX when ctrl:
        stashFiles(ref, selected);
      case LogicalKeyboardKey.keyC when ctrl:
        _restoreStash(files, selected, behind: false);
      case LogicalKeyboardKey.keyV when ctrl:
        _restoreStash(files, selected, behind: true);
      case LogicalKeyboardKey.delete:
        // 和右键菜单的「移出列表」一致：只从这张表里拿掉，磁盘上的文件不动。
        removeFiles(ref, selected);
      case LogicalKeyboardKey.arrowUp:
        _moveSelection(files, selected, -1);
      case LogicalKeyboardKey.arrowDown:
        _moveSelection(files, selected, 1);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  /// 切换勾选：整批都勾着就全取消，否则全勾上。
  void _toggleChecked(List<String> ids) {
    if (ids.isEmpty) return;
    final Set<String> targets = ids.toSet();
    final bool allChecked = ref
        .read(fileListProvider)
        .every((FileInfo file) => !targets.contains(file.id) || file.checked);
    checkFiles(ref, ids, !allChecked);
  }

  /// 暂存区取出：插到最后一个选中项的前面 / 后面。
  ///
  /// 暂存区为空时 [restoreStash] 自己什么都不做，这里不用再判断。
  void _restoreStash(
    List<FileInfo> files,
    List<String> selected, {
    required bool behind,
  }) {
    if (selected.isEmpty) return;
    final int at = files.indexWhere(
      (FileInfo file) => file.id == selected.last,
    );
    if (at < 0) return;
    restoreStash(ref, files[at], behind: behind);
  }

  /// 上下键在列表里挪一个；到头折回另一端。
  void _moveSelection(List<FileInfo> files, List<String> selected, int step) {
    if (files.isEmpty) return;
    final int current = selected.isEmpty
        ? -1
        : files.indexWhere((FileInfo file) => file.id == selected.last);
    final int next;
    if (step < 0) {
      next = current <= 0 ? files.length - 1 : current - 1;
    } else {
      next = current < 0 || current >= files.length - 1 ? 0 : current + 1;
    }
    ref.read(selectionControllerProvider).setIds(<String>[files[next].id]);
  }
}
