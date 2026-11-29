import 'package:once_power/src/rust/api/model.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'list.g.dart';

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
