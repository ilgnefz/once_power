import 'package:flutter_multi_select_reorder/flutter_multi_select_reorder.dart';
import 'package:once_power/enmu/sort.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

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
  /// grid 只显示图片：先把重排算在图片子集上，再按顺序填回原来的图片槽位，
  /// 这样非图片项不会被挪走。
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

  void updateChecked(String id, bool value) => state = state.map((e) {
    if (e.id == id) e.checked = value;
    return e;
  }).toList();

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

  final List<FileInfo> sorted = List<FileInfo>.of(files);
  switch (type) {
    case SortType.defaultSort:
      return files;
    case SortType.nameAscending:
    case SortType.nameDescending:
      // TODO: 名称排序还没接（旧版是中文按拼音、数字按自然序），先保持原顺序。
      return files;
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
