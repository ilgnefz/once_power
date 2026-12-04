import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_multi_select_reorder/flutter_multi_select_reorder.dart';
import 'package:once_power/core/notification.dart';
import 'package:once_power/core/update/update.dart';
import 'package:once_power/enmu/context_menu.dart';
import 'package:once_power/model/file.dart';
import 'package:once_power/provider/controller.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/provider/undo.dart';
import 'package:once_power/src/rust/api/model.dart';

/// 右键菜单里批量动作要作用的那批 id。
///
/// 右键时会先把右键的那条并进选中（见 `showRightContextMenu`），所以这里通
/// 常就是用户多选出来的整批；[fallback] 只兜个底 —— 万一选中意外为空，菜单
/// 项也不该点了没反应。
///
/// controller 里可能留着当前视图看不见的 id（grid 只显示图片），不在这里
/// 过滤：移动 / 删除本来就是按 id 做，看不见的那些不该被悄悄漏掉。
List<String> selectedFileIds(WidgetRef ref, FileInfo fallback) {
  final List<String> ids = ref
      .read(selectionControllerProvider)
      .selectedIds
      .whereType<String>()
      .toList(growable: false);
  return ids.isEmpty ? <String>[fallback.id] : ids;
}

/// 勾选 / 取消勾选整批选中项。
///
/// `checked` 是「参与重命名」的开关，改完必须重算：只改状态不重算的话，
/// 新名会停在上一轮的结果上，看起来像没生效。
void checkFiles(WidgetRef ref, List<String> ids, bool value) {
  if (ids.isEmpty) return;
  ref.read(fileListProvider.notifier).setChecked(ids, value);
  requestUpdateName(ref);
}

/// 同 [removeFiles]，但直接收容器而不是 [WidgetRef]。
///
/// 删除文件是「先把文件丢进回收站、成功了再从列表拿掉」：await 回来时用户
/// 可能已经切走、页面销毁了，这时 `WidgetRef` 会抛「used after dispose」，
/// 而容器还活着。删除只在整理页有，整理模式不做名字重算，所以这里不调
/// [requestUpdateName]。
void removeFilesBy(ProviderContainer container, List<String> ids) {
  if (ids.isEmpty) return;
  container.read(fileListProvider.notifier).removeIds(ids);
  container.read(selectionControllerProvider).clear();
  container.read(originPathsProvider.notifier).removeAll(ids);
}

/// 把整批选中项从列表移除，并清空选中。
///
/// 清空不是顺手做的事：被删掉的 id 留在 controller 里不会自己消失，之后的
/// 批量动作会继续把它们算进去，角标数量也会对不上。
void removeFiles(WidgetRef ref, List<String> ids) {
  if (ids.isEmpty) return;
  ref.read(fileListProvider.notifier).removeIds(ids);
  ref.read(selectionControllerProvider).clear();
  // 这些文件已经不在列表里了，撤销记录跟着作废 —— 否则底部撤销按钮会
  // 一直亮着，点下去却只提示「没有可撤销的重命名」。
  ref.read(originPathsProvider.notifier).removeAll(ids);
  requestUpdateName(ref);
}

/// 网格视图下把列表里显示不出来的文件移出列表（对齐旧版 `filterFile`）。
///
/// 两个视图必须是同一批文件：list 里能看见、能选中改名的文件，切到 grid
/// 就凭空消失，用户会以为文件丢了。整理模式不调 —— 那里按类型/组搬文件夹，
/// 把一个类别直接删掉等于丢文件。
///
/// 移除后一并清掉选中与撤销记录：MultiSelectController 里留着的 id 不会自己
/// 消失，底部「已选 N」会对不上实际列表；撤销记录留着则会让撤销按钮亮着却
/// 点不动。只删掉被移除的那些 id，保留下来的图片/视频选中状态不受影响。
///
/// 收 [ProviderContainer] 而不是 [WidgetRef]：扫描收尾在 provider 里也要调，
/// 那条路径上没有 WidgetRef（对齐 [updateNameBy] 的做法）。
int filterFilesForGrid(ProviderContainer container) {
  final List<String> removed = <String>[
    for (final FileInfo file in container.read(fileListProvider))
      if (!file.inGridView) file.id,
  ];
  if (removed.isEmpty) return 0;
  final Set<String> drop = removed.toSet();
  container.read(fileListProvider.notifier).removeIds(removed);
  final MultiSelectController controller = container.read(
    selectionControllerProvider,
  );
  controller.setIds(
    controller.selectedIds
        .whereType<String>()
        .where((String id) => !drop.contains(id))
        .toList(),
  );
  container.read(originPathsProvider.notifier).removeAll(removed);
  showFilterNotification(removed.length);
  return removed.length;
}

/// 影视模式只处理视频：把非视频移出列表（对齐 [filterFilesForGrid]）。
///
/// 影视模式算的是「剧名 + 季集」，图片 / 文档 / 文件夹跟着改名没有意义；
/// 而「已选 N」「重命名」都按整张列表算，留着它们只会被顺手改掉。
///
/// 和 grid 那条一样收 [ProviderContainer]：扫描收尾要在 provider 里调，
/// 那条路径上没有 WidgetRef。
int filterFilesForTV(ProviderContainer container) {
  final List<String> removed = <String>[
    for (final FileInfo file in container.read(fileListProvider))
      if (file.fileType != FileType.video) file.id,
  ];
  if (removed.isEmpty) return 0;
  final Set<String> drop = removed.toSet();
  container.read(fileListProvider.notifier).removeIds(removed);
  final MultiSelectController controller = container.read(
    selectionControllerProvider,
  );
  controller.setIds(
    controller.selectedIds
        .whereType<String>()
        .where((String id) => !drop.contains(id))
        .toList(),
  );
  container.read(originPathsProvider.notifier).removeAll(removed);
  showTVFilterNotification(removed.length);
  return removed.length;
}

/// 批量选择：把选中换成与 [file] 同类型 / 同路径 / 同组的全部条目。
///
/// 是「替换」不是「追加」：菜单语义是「把它们都选上」，用户点完看到的就是
/// 这一批，再右键任一成员就能整批操作。
void selectSameAs(WidgetRef ref, FileInfo file, SameField field) {
  final List<String> ids = matchingIds(ref, file, field);
  if (ids.isEmpty) return;
  ref.read(selectionControllerProvider).setIds(ids);
}

/// 批量移除：把与 [file] 同类型 / 同路径 / 同组的全部条目移出列表。
void removeSameAs(WidgetRef ref, FileInfo file, SameField field) {
  removeFiles(ref, matchingIds(ref, file, field));
}

/// 按当前显示顺序取匹配的 id。
///
/// 走 [sortListProvider] 而不是底层 state：选中的先后决定角标编号，按用户
/// 眼里的顺序编 1、2、3 比按内部存储顺序更自然。
List<String> matchingIds(WidgetRef ref, FileInfo file, SameField field) =>
    <String>[
      for (final FileInfo e in ref.read(sortListProvider))
        if (_isSame(e, file, field)) e.id,
    ];

bool _isSame(FileInfo a, FileInfo b, SameField field) => switch (field) {
  SameField.type => a.fileType == b.fileType,
  SameField.folder => a.folder == b.folder,
  SameField.group => a.group == b.group,
};
