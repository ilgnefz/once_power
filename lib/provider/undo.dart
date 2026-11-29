import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'undo.g.dart';

/// 改名前路径：文件 id → 原路径，撤销时靠它搬回去。
///
/// 只在第一次改名时记一次：连着改两次再撤销，应该回到最初的位置，而不是
/// 上一次的名字。放在内存里而不是存档里 —— 重启后列表会重新扫描，id 全是
/// 新的，存下来也对不上任何条目。
///
/// 单独抽成 provider 是为了让底部撤销按钮知道「有没有东西可撤」：空表时
/// 按钮整个不出现。
@Riverpod(keepAlive: true)
class OriginPaths extends _$OriginPaths {
  @override
  Map<String, String> build() => const <String, String>{};

  /// 记一条。已经有记录就不动 —— 记的是最初那个路径。
  void putIfAbsent(String id, String path) {
    if (state.containsKey(id)) return;
    state = <String, String>{...state, id: path};
  }

  /// 撤销成功 / 文件被移出列表后清掉这些记录。
  void removeAll(Iterable<String> ids) {
    final Set<String> drop = ids.toSet();
    if (!state.keys.any(drop.contains)) return;
    state = <String, String>{
      for (final MapEntry<String, String> entry in state.entries)
        if (!drop.contains(entry.key)) entry.key: entry.value,
    };
  }

  void clear() => state = const <String, String>{};
}
