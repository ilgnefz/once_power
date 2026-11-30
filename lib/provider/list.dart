import 'package:once_power/src/rust/api/model.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'file.dart';

part 'list.g.dart';

/// 每种类型有几个文件。
///
/// 顺序就是这些类型在列表里第一次出现的先后 —— 筛选菜单照这个顺序排，
/// 用户看到的就是「列表里先有的是什么类型」。没有文件的类型不出现。
@riverpod
Map<FileType, int> typeCounts(Ref ref) {
  final Map<FileType, int> counts = <FileType, int>{};
  for (final FileInfo file in ref.watch(fileListProvider)) {
    counts[file.fileType] = (counts[file.fileType] ?? 0) + 1;
  }
  return counts;
}

/// 每种类型下出现过的扩展名，各自排好序。
///
/// 扩展名筛选面板按它分组显示：图片一类下是 jpg / png / webp……
@riverpod
Map<FileType, List<String>> extensionGroups(Ref ref) {
  final Map<FileType, List<String>> groups = <FileType, List<String>>{};
  for (final FileInfo file in ref.watch(fileListProvider)) {
    if (file.ext.isEmpty) continue;
    final List<String> exts = groups.putIfAbsent(
      file.fileType,
      () => <String>[],
    );
    if (!exts.contains(file.ext)) exts.add(file.ext);
  }
  for (final List<String> exts in groups.values) {
    exts.sort();
  }
  return groups;
}

/// 列表里出现过的文件夹，按第一次出现的先后。
@riverpod
List<String> folderList(Ref ref) {
  final List<String> folders = <String>[];
  for (final FileInfo file in ref.watch(fileListProvider)) {
    if (!folders.contains(file.folder)) folders.add(file.folder);
  }
  return folders;
}

/// 暂存区：从列表里「拿出来先放一边」的文件。
///
/// 只存 [FileInfo] 本身，顺序就是它们在原列表里的先后。取出时按这份顺序
/// 整块插回列表，所以连续暂存几批、再一次取出，看到的仍是原来的相对顺序。
@riverpod
class StashList extends _$StashList {
  @override
  List<FileInfo> build() => [];

  /// 注意别用 `state.addAll`：原地改列表不换引用，riverpod 认为状态没变，
  /// 依赖它的角标（TopStash）永远不会刷新。这里换成新列表。
  void addAll(List<FileInfo> files) {
    if (files.isEmpty) return;
    state = <FileInfo>[...state, ...files];
  }

  void clear() {
    if (state.isEmpty) return;
    state = <FileInfo>[];
  }
}
