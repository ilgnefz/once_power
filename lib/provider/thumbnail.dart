import 'dart:typed_data';

import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'thumbnail.g.dart';

/// 视频封面的字节，按文件 id 存。
///
/// 单独放一个 provider，而不是写回 `FileInfo.visual` 再 `state = ...`：
///
/// - 生成队列是一张一张出结果的，每出一张就替换整份文件列表，会让整个列表
///   重建一次——几百个视频就是几百次全量重建，滚动时肉眼可见地卡；
/// - 这里按 id 存，`VideoView` 用 `select` 只订阅自己那一条，一张封面落地
///   只重建那一格。
///
/// `FileInfo.visual.thumbnail` 仍然会写（生成队列靠它判断「这张已经出过了」），
/// 只是不再由它触发重建。
///
/// `keepAlive` 必须开：封面是按 id 攒的内存缓存，跟着 widget 生命周期销毁
/// 的话，滚动出视野再滚回来就要从磁盘重新读一遍。
@Riverpod(keepAlive: true)
class VideoThumbnails extends _$VideoThumbnails {
  @override
  Map<String, Uint8List> build() => const <String, Uint8List>{};

  void put(String id, Uint8List bytes) {
    if (identical(state[id], bytes)) return;
    state = <String, Uint8List>{...state, id: bytes};
  }

  void clear() {
    if (state.isEmpty) return;
    state = const <String, Uint8List>{};
  }

  /// 丢掉当前列表里已经没有的 id：换了一批文件之后，旧封面不该一直占着内存。
  void retainOnly(Set<String> ids) {
    final int before = state.length;
    final Map<String, Uint8List> next = <String, Uint8List>{
      for (final MapEntry<String, Uint8List> entry in state.entries)
        if (ids.contains(entry.key)) entry.key: entry.value,
    };
    if (next.length != before) state = next;
  }
}
