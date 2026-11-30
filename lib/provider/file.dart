import 'dart:typed_data';

import 'package:flutter_multi_select_reorder/flutter_multi_select_reorder.dart';
import 'package:once_power/core/collate.dart';
import 'package:once_power/enmu/move.dart';
import 'package:once_power/enmu/sort.dart';
import 'package:once_power/model/rename.dart';
import 'package:once_power/src/rust/api/model.dart';
// `select` 是 riverpod 的扩展，riverpod_annotation 不导出它。
import 'package:flutter_riverpod/flutter_riverpod.dart'
    show ProviderListenableSelect;
import 'package:path/path.dart' as p;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'scan.dart';
import 'switch.dart';

part 'file.g.dart';

@riverpod
class FileList extends _$FileList {
  @override
  List<FileInfo> build() => [];

  void add(FileInfo value) => state = [...state, value];

  void addAll(List<FileInfo> value) => state = [...state, ...value];

  void remove(FileInfo value) =>
      state = state.where((element) => element != value).toList();

  // void insertAt(int index, List<FileInfo> files) {
  //   if (index == 0) {
  //     state = [...files, ...state];
  //   } else if (index == state.length) {
  //     state = [...state, ...files];
  //   } else {
  //     state = [...state.take(index), ...files, ...state.skip(index)];
  //   }
  // }

  void reorder(List<int> oldIndices, List<int> newIndices) =>
      state = applyMultiReorder(state, oldIndices, newIndices);

  /// 只重排 `slots` 这些位置上的条目，其它位置保持不动。
  /// grid 只显示图片和视频：先把重排算在这个子集上，再按顺序填回原来的槽位，
  /// 这样其它项不会被挪走。
  void reorderAtSlots(
    List<int> slots,
    List<int> oldIndices,
    List<int> newIndices,
  ) {
    final List<FileInfo> next = List<FileInfo>.of(state);
    final List<FileInfo> reordered = applyMultiReorder(
      <FileInfo>[for (final int i in slots) state[i]],
      oldIndices,
      newIndices,
    );
    for (int i = 0; i < slots.length; i++) {
      next[slots[i]] = reordered[i];
    }
    state = next;
  }

  void clear() => state = [];

  /// 整表替换。用在「把当前显示顺序固化成真实顺序」这类场景。
  void setList(List<FileInfo> files) => state = files;

  /// 把 [ids] 里的一批条目整块搬到开头 / 中间 / 末尾。
  ///
  /// 块内部按它们在列表里的现有顺序排，不是点选顺序 —— 用户看到的就是
  /// 「这一块整体挪过去」，顺序不该悄悄变。中间是「剩下的条目折半处」，
  /// 这样块大致落在正中，而不是每次都偏上。
  void moveTo(List<String> ids, MovePosition position) {
    if (ids.isEmpty) return;
    final Set<String> targets = ids.toSet();
    final List<FileInfo> moved = <FileInfo>[
      for (final FileInfo file in state)
        if (targets.contains(file.id)) file,
    ];
    if (moved.isEmpty) return;
    final List<FileInfo> rest = <FileInfo>[
      for (final FileInfo file in state)
        if (!targets.contains(file.id)) file,
    ];
    final int index = switch (position) {
      MovePosition.first => 0,
      MovePosition.middle => rest.length ~/ 2,
      MovePosition.last => rest.length,
    };
    state = <FileInfo>[...rest.take(index), ...moved, ...rest.skip(index)];
  }

  /// 把 [files] 整块插到 id 为 [anchorId] 的条目前面 / 后面。
  ///
  /// 锚点已经被移走（拿到的 [FileInfo] 是旧快照）时退回到末尾，总比什么都不
  /// 插、让文件看起来凭空消失要好。
  void insertNear(
    String anchorId,
    List<FileInfo> files, {
    bool behind = false,
  }) {
    if (files.isEmpty) return;
    final int index = state.indexWhere((FileInfo e) => e.id == anchorId);
    final int at = index < 0 ? state.length : index + (behind ? 1 : 0);
    state = <FileInfo>[...state.take(at), ...files, ...state.skip(at)];
  }

  /// 整批设组（空串 = 取消分组）。
  ///
  /// 与 [setChecked] 一样一次遍历、一次写入：给几千个文件逐个设组要是每条都
  /// 通知一次，列表会卡住。
  void setGroup(Iterable<String> ids, String group) {
    final Set<String> targets = ids.toSet();
    if (targets.isEmpty) return;
    final List<FileInfo> next = List<FileInfo>.of(state);
    bool changed = false;
    for (final FileInfo file in next) {
      if (!targets.contains(file.id) || file.group == group) continue;
      file.group = group;
      changed = true;
    }
    if (changed) state = next;
  }

  /// 按「id → 组名」整批设组：条件分组 / 自动分组都是先算好一张表再写一次。
  void setGroups(Map<String, String> byId) {
    if (byId.isEmpty) return;
    final List<FileInfo> next = List<FileInfo>.of(state);
    bool changed = false;
    for (final FileInfo file in next) {
      final String? group = byId[file.id];
      if (group == null || file.group == group) continue;
      file.group = group;
      changed = true;
    }
    if (changed) state = next;
  }

  void updateChecked(String id, bool value) => state = state.map((e) {
    if (e.id == id) e.checked = value;
    return e;
  }).toList();

  /// 整批勾选 / 取消勾选：一次遍历、最多一次状态写入。
  ///
  /// 逐条调 [updateChecked] 时每条都要复制整表并通知一次，批量勾选几千条
  /// 就是几千次重建；这里没命中或本来就相等时干脆不发通知。
  void setChecked(Iterable<String> ids, bool value) {
    final Set<String> targets = ids.toSet();
    if (targets.isEmpty) return;
    final List<FileInfo> next = List<FileInfo>.of(state);
    bool changed = false;
    for (final FileInfo file in next) {
      if (!targets.contains(file.id) || file.checked == value) continue;
      file.checked = value;
      changed = true;
    }
    if (changed) state = next;
  }

  /// 整批移除，[remove] 的批量版（同上，避免逐条通知）。
  void removeIds(Iterable<String> ids) {
    final Set<String> targets = ids.toSet();
    if (targets.isEmpty) return;
    final List<FileInfo> next = <FileInfo>[
      for (final FileInfo file in state)
        if (!targets.contains(file.id)) file,
    ];
    if (next.length != state.length) state = next;
  }

  void toggleAllChecked(bool check) => state = state.map((e) {
    if (e.checked != check) e.checked = check;
    return e;
  }).toList();

  void updateName(String id, String name) => state = state.map((e) {
    if (e.id == id) e.newName = name;
    return e;
  }).toList();

  /// 整批写回重命名结果：一次遍历、一次状态写入。
  ///
  /// 逐条调 [updateName] / [updateExt] 是 O(n²) —— 每次都要复制整表并通知
  /// 一次监听者；几万个文件时这里是唯一的耗时点。
  /// [names] / [exts] 都以 id 为键，没有的就保持原值。
  void updateRenamed({Map<String, String>? names, Map<String, String>? exts}) {
    final bool noNames = names == null || names.isEmpty;
    final bool noExts = exts == null || exts.isEmpty;
    if (noNames && noExts) return;
    final List<FileInfo> next = List<FileInfo>.of(state);
    for (final FileInfo e in next) {
      final String? name = names?[e.id];
      if (name != null) e.newName = name;
      final String? ext = exts?[e.id];
      if (ext != null) e.newExt = ext;
    }
    state = next;
  }

  void updateExt(String id, String ext) => state = state.map((e) {
    if (e.id == id) e.newExt = ext;
    return e;
  }).toList();

  /// 写一个视频封面字节到 `visual.thumbnail`。
  ///
  /// [bytes] 为空字节表示生成失败，VideoView 据此落到错误图；
  /// Rust 侧扫描时只填了宽高，这里整体重建 [VisualInfo] 把缩略图补上。
  /// 一次一张即可：生成队列本身是逐张回调的，不必像重命名那样批量。
  void updateThumbnail(String id, Uint8List bytes) {
    final int index = state.indexWhere((FileInfo e) => e.id == id);
    if (index < 0) return;
    final VisualInfo? visual = state[index].visual;
    final VisualInfo next = VisualInfo(
      width: visual?.width ?? 0,
      height: visual?.height ?? 0,
      thumbnail: bytes,
    );
    final List<FileInfo> updated = List<FileInfo>.of(state);
    updated[index].visual = next;
    state = updated;
  }

  /// 清掉所有视频封面，让它们重新进生成队列。
  ///
  /// 用在「改了封面截取时间」之后：已有封面是旧时间截的，不清成 null
  /// 生成队列会认为这些视频已经有封面而直接跳过。宽高留着不动。
  void clearThumbnails() {
    bool changed = false;
    final List<FileInfo> next = List<FileInfo>.of(state);
    for (int i = 0; i < next.length; i++) {
      final FileInfo file = next[i];
      final VisualInfo? visual = file.visual;
      if (file.fileType != FileType.video || visual == null) continue;
      if (visual.thumbnail == null) continue;
      next[i].visual = VisualInfo(
        width: visual.width,
        height: visual.height,
        thumbnail: null,
      );
      changed = true;
    }
    if (changed) state = next;
  }

  /// 修改文件日期后一次性回写三个时间戳（毫秒）。逐条写会让列表刷新 N 次。
  void applyDates(
    Map<String, ({int? created, int? modified, int? accessed})> dates,
  ) {
    if (dates.isEmpty) return;
    final List<FileInfo> next = List<FileInfo>.of(state);
    bool changed = false;
    for (final FileInfo file in next) {
      final ({int? created, int? modified, int? accessed})? value =
          dates[file.id];
      if (value == null) continue;
      if (value.created != null) file.created = value.created;
      if (value.modified != null) file.modified = value.modified;
      if (value.accessed != null) file.accessed = value.accessed;
      changed = true;
    }
    if (changed) state = next;
  }

  /// 两步重命名的第一步之后：记下临时路径。
  ///
  /// 记进状态是为了「第二步出意外」时还知道文件此刻叫什么；正常收尾时
  /// [applyRenamed] 会一起清掉。
  void setTempPaths(Map<String, String> byId) {
    if (byId.isEmpty) return;
    final List<FileInfo> next = List<FileInfo>.of(state);
    for (final FileInfo file in next) {
      final String? path = byId[file.id];
      if (path != null) file.tempPath = path;
    }
    state = next;
  }

  /// 重命名成功后回写：原名 / 后缀 / 完整路径，顺便清掉临时路径。
  ///
  /// 一次遍历、一次通知 —— 几千个文件逐条写是 O(n²)，每次都要复制整表。
  void applyRenamed(Map<String, RenamedFile> byId) {
    if (byId.isEmpty) return;
    final List<FileInfo> next = List<FileInfo>.of(state);
    for (final FileInfo file in next) {
      final RenamedFile? result = byId[file.id];
      if (result == null) continue;
      file.name = result.name;
      file.ext = result.ext;
      file.path = result.path;
      file.tempPath = '';
    }
    state = next;
  }

  /// 整理（移动）成功后回写：路径、所在文件夹、原名。
  ///
  /// 复用 [RenamedFile]：搬进目标文件夹时目标可能已经有个同名文件，会加上
  /// 序号，名字也就跟着变了。[folder] 必须一起写 —— 列表的「文件夹」列和
  /// 右键菜单的「同路径」都读它，只改 path 的话那一列会停在旧值。
  void applyMoved(Map<String, RenamedFile> byId) {
    if (byId.isEmpty) return;
    final List<FileInfo> next = List<FileInfo>.of(state);
    for (final FileInfo file in next) {
      final RenamedFile? result = byId[file.id];
      if (result == null) continue;
      file.name = result.name;
      file.ext = result.ext;
      file.path = result.path;
      file.folder = p.dirname(result.path);
    }
    state = next;
  }

  /// 只清临时路径：第二步失败、文件已经搬回原位的那些。
  void clearTempPaths(Iterable<String> ids) {
    final Set<String> targets = ids.toSet();
    if (targets.isEmpty) return;
    final List<FileInfo> next = List<FileInfo>.of(state);
    bool changed = false;
    for (final FileInfo file in next) {
      if (!targets.contains(file.id) || file.tempPath.isEmpty) continue;
      file.tempPath = '';
      changed = true;
    }
    if (changed) state = next;
  }
}

/// 列表的展示顺序：用户添加的顺序（默认）或按某个字段排。
///
/// 只有默认顺序直接返回原列表，其余都在副本上排序 —— 列表里的 [FileInfo]
/// 是共享对象，原地 `sort` 会改掉 provider 的状态。
///
/// 所有比较都带「名称 → 路径」兜底：`List.sort` 不保证稳定，键相同的文件每次
/// 重算顺序都可能变，而顺序又决定分类序号，看起来就是序号乱跳。
/// 路径唯一，所以兜底之后结果完全确定。
@riverpod
List<FileInfo> sortList(Ref ref) {
  final List<FileInfo> files = ref.watch(fileListProvider);
  final SortType type = ref.watch(currentSortProvider);
  if (type == SortType.defaultSort || files.length < 2) return files;
  // 扫描期间列表每 16ms 追加一批，这时候重排等于把整张表排上千遍。
  // 界面上这时按加入顺序往下滚，扫完 running 变 false 再排一次（会跳一下，
  // 但比每帧排一遍整张表便宜得多）。
  if (ref.watch(scanProvider.select((ScanState s) => s.running))) return files;

  final List<FileInfo> sorted = List<FileInfo>.of(files);
  switch (type) {
    case SortType.defaultSort:
      return files;
    case SortType.nameAscending:
    case SortType.nameDescending:
      // 排序键由 Rust 侧按 CLDR 规则生成：中文拼音、数字按数值。
      final List<Uint8List> keys = collationKeys(<String>[
        for (final FileInfo file in files) file.name,
      ]);
      // 「英文名在前」= 先比脚本分组，再比排序键。分组预计算成 int 列表，
      // 否则比较器每次调用都要跑一遍正则（n log n 次）。
      final bool latinFirst = ref.watch(latinFirstProvider);
      final List<int> buckets = latinFirst
          ? <int>[for (final FileInfo file in files) scriptBucket(file.name)]
          : const <int>[];
      final bool ascending = type == SortType.nameAscending;
      final List<int> order = List<int>.generate(files.length, (int i) => i);
      order.sort((int a, int b) {
        final int result = _compare(
          files[a],
          files[b],
          latinFirst && buckets[a] != buckets[b]
              ? buckets[a] - buckets[b]
              : compareCollationKeys(keys[a], keys[b]),
        );
        // 降序是整体倒序（分组也跟着反），和系统文件管理器一致。
        return ascending ? result : -result;
      });
      return <FileInfo>[for (final int i in order) files[i]];
    case SortType.dateAscending:
      sorted.sort(
        (FileInfo a, FileInfo b) =>
            _compare(a, b, _timestamp(a).compareTo(_timestamp(b))),
      );
    case SortType.dateDescending:
      sorted.sort(
        (FileInfo a, FileInfo b) =>
            -_compare(a, b, _timestamp(a).compareTo(_timestamp(b))),
      );
    case SortType.typeAscending:
      sorted.sort(
        (FileInfo a, FileInfo b) => _compare(a, b, a.ext.compareTo(b.ext)),
      );
    case SortType.typeDescending:
      sorted.sort(
        (FileInfo a, FileInfo b) => -_compare(a, b, a.ext.compareTo(b.ext)),
      );
    case SortType.checkAscending:
      sorted.sort(
        (FileInfo a, FileInfo b) =>
            _compare(a, b, a.checked == b.checked ? 0 : (a.checked ? -1 : 1)),
      );
    case SortType.checkDescending:
      sorted.sort(
        (FileInfo a, FileInfo b) =>
            -_compare(a, b, a.checked == b.checked ? 0 : (a.checked ? -1 : 1)),
      );
    case SortType.sizeAscending:
      sorted.sort(
        (FileInfo a, FileInfo b) => _compare(a, b, a.size.compareTo(b.size)),
      );
    case SortType.sizeDescending:
      sorted.sort(
        (FileInfo a, FileInfo b) => -_compare(a, b, a.size.compareTo(b.size)),
      );
    case SortType.groupAscending:
      sorted.sort(
        (FileInfo a, FileInfo b) => _compare(a, b, a.group.compareTo(b.group)),
      );
    case SortType.groupDescending:
      sorted.sort(
        (FileInfo a, FileInfo b) => -_compare(a, b, a.group.compareTo(b.group)),
      );
    case SortType.folderAscending:
      sorted.sort(
        (FileInfo a, FileInfo b) =>
            _compare(a, b, a.folder.compareTo(b.folder)),
      );
    case SortType.folderDescending:
      sorted.sort(
        (FileInfo a, FileInfo b) =>
            -_compare(a, b, a.folder.compareTo(b.folder)),
      );
  }
  return sorted;
}

/// 主键相同时按名称、再按路径兜底。
int _compare(FileInfo a, FileInfo b, int result) {
  if (result != 0) return result;
  final int byName = a.name.compareTo(b.name);
  if (byName != 0) return byName;
  return a.path.compareTo(b.path);
}

/// 创建时间（毫秒）。缺失的当作 0，排在最早。
int _timestamp(FileInfo file) => file.created?.toInt() ?? 0;

@riverpod
class PreviewFile extends _$PreviewFile {
  @override
  FileInfo? build() => null;

  void update(FileInfo? file) => state = file;
}
