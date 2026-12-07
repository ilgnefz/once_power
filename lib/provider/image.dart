import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 解码失败的文件 id。
///
/// Flutter 的 ImageCache 不缓存失败结果：选中、滚动、切换视图导致组件重建时，
/// 同一个坏文件会被反复读取、反复解码。这里把失败记下来，重建时直接画错误图，
/// 只有文件列表被清空重扫时才清掉，给一次重新尝试的机会。
final imageFailuresProvider = NotifierProvider<ImageFailures, Set<String>>(
  ImageFailures.new,
);

class ImageFailures extends Notifier<Set<String>> {
  @override
  Set<String> build() => const <String>{};

  void mark(String id) {
    if (state.contains(id)) return;
    state = <String>{...state, id};
  }

  void clear(String id) {
    if (!state.contains(id)) return;
    state = <String>{...state}..remove(id);
  }

  void clearAll() {
    if (state.isEmpty) return;
    state = const <String>{};
  }
}

/// 在 `errorBuilder` 里调用：下一帧再把 id 记成失败，避免在 build 期间改状态。
void markImageFailed(WidgetRef ref, BuildContext context, String id) {
  if (ref.read(imageFailuresProvider).contains(id)) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!context.mounted) return;
    ref.read(imageFailuresProvider.notifier).mark(id);
  });
}
