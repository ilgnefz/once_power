import 'package:flutter/foundation.dart';
import 'package:flutter_drag_expansion/flutter_drag_expansion.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/core/sort.dart';
import 'package:once_power/core/tv/tv.dart';
import 'package:once_power/core/update/update.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/provider/tv.dart';
import 'package:once_power/src/rust/api/model.dart';

/// 影视视图：一次拖动落地。
///
/// [next] 是 `DragExpansionList` 拖完之后的分组列表，三件事一起变：
///
/// 1. **分组顺序** —— 直接就是 [next] 里分组的先后；
/// 2. **文件归属** —— 跨组拖过去的文件要记进 `moved`，否则重新分组时又被
///    文件名解析拽回原来的组（搬完白搬）；
/// 3. **文件顺序** —— 组内换位、跨组搬动之后，把全局视频顺序按 [next] 展平
///    的顺序重排；非视频文件的位置一个都不动。
///
/// 分组本身是按文件名解析出来的，写不进去，所以顺序 / 改派只能记到
/// [TvGroupLayout] 里（它会持久化，切走再回来还在）。
void reorderTv(WidgetRef ref, List<DragExpansionFolder> next) {
  if (next.isEmpty) return;
  // 显示顺序可能是「排序」算出来的副本：先固化成真实顺序，写回才换得动
  // ——和列表 / 网格拖动是同一条规矩。
  freezeOrder(ref);
  final TVLayout prev = ref.read(tvGroupLayoutProvider);
  final List<FileInfo> files = ref.read(fileListProvider);
  final Map<String, FileInfo> byId = <String, FileInfo>{
    for (final FileInfo file in files) file.id: file,
  };

  final List<String> order = <String>[];
  final Map<String, String> moved = <String, String>{...prev.moved};
  for (final DragExpansionFolder folder in next) {
    order.add(folder.id);
    for (final DragExpansionFile file in folder.files) {
      final FileInfo? info = byId[file.id];
      if (info == null) continue;
      // 「本该在哪一组」只看文件名，不看 moved：否则被改派过的文件再拖回原组，
      // 这条记录永远清不掉，下次解析还是把它拽走。
      final String parsed = parseVideoName(info.name).groupId;
      if (parsed == folder.id) {
        moved.remove(file.id);
      } else {
        moved[file.id] = folder.id;
      }
    }
  }

  // 拖空的组留着（空文件夹占位），否则把最后一个文件拖走时，那个组会连同
  // 标题一起消失，看着像「拖没了」。
  final List<String> kept = <String>{
    ...prev.kept,
    for (final DragExpansionFolder folder in next)
      if (folder.files.isEmpty) folder.id,
  }.toList();

  ref
      .read(tvGroupLayoutProvider.notifier)
      .apply(
        TVLayout(
          order: order,
          moved: moved,
          kept: kept,
          renamed: prev.renamed,
          // 手动指定过的类型要一起带过去，否则拖一下分组，之前把「其他视频」
          // 改成剧集 / 电影的结果就没了。
          kinds: prev.kinds,
        ),
      );

  // 归属 / 分组顺序已经写好了，再落文件顺序（会触发一次重新分组 + 重算名字）。
  final List<String> ids = <String>[
    for (final DragExpansionFolder folder in next)
      for (final DragExpansionFile file in folder.files) file.id,
  ];
  _applyVideoOrder(ref, ids);
}

/// 把 [ids]（拖完之后的组内顺序展平）写回**全局视频顺序**。
///
/// 只在这些视频占的位置上按新顺序重排，别的文件（非视频、以及拖动期间新扫进来
/// 的）原位不动。数量对不上就不写——宁可这次拖动不生效，也别拿一份对不上的
/// 顺序去挤掉别人的位置。
void _applyVideoOrder(WidgetRef ref, List<String> ids) {
  final List<FileInfo> files = ref.read(fileListProvider);
  final Map<String, FileInfo> byId = <String, FileInfo>{
    for (final FileInfo file in files) file.id: file,
  };
  final List<String> current = <String>[
    for (final FileInfo file in files)
      if (file.fileType == FileType.video) file.id,
  ];
  final Set<String> members = ids.toSet();
  final List<int> slots = <int>[
    for (int i = 0; i < current.length; i++)
      if (members.contains(current[i])) i,
  ];
  if (slots.length != ids.length ||
      slots.isEmpty ||
      // 组内顺序没变（只是换了分组顺序）就别白跑一遍重命名。
      listEquals(<String>[for (final int i in slots) current[i]], ids)) {
    return;
  }
  final List<String> nextIds = List<String>.of(current);
  for (int i = 0; i < slots.length; i++) {
    nextIds[slots[i]] = ids[i];
  }
  if (listEquals(nextIds, current)) return;
  final List<FileInfo> next = <FileInfo>[];
  int i = 0;
  for (final FileInfo file in files) {
    next.add(file.fileType == FileType.video ? byId[nextIds[i++]]! : file);
  }
  ref.read(fileListProvider.notifier).setList(next);
  // 顺序决定分类序号，排完要重算一遍名字（和列表拖动同一条）。
  requestUpdateName(ref);
}
