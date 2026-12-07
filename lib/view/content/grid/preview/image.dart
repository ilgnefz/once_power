import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/provider/image.dart';
import 'package:once_power/widget/content/image.dart';

import '../error.dart';
import '../loading.dart';

class PreviewImage extends ConsumerWidget {
  const PreviewImage({
    super.key,
    required this.id,
    required this.file,
    this.thumbnail,
    this.needsCover = false,
  });

  final String id;
  final String file;

  /// 后台队列生成的封面（目前是 psd）。有就先画它：Flutter 的 Image 读不了
  /// psd，交给 `Image.file` 只会落到错误图。
  final Uint8List? thumbnail;

  /// 这个格式必须靠后台封面才能显示。此时 [thumbnail] 为 null 表示还在生成，
  /// 不能回落到 `Image.file`（必然失败），显示加载中即可。
  final bool needsCover;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool failed = ref.watch(
      imageFailuresProvider.select((Set<String> ids) => ids.contains(id)),
    );
    return InteractiveViewer(
      key: ValueKey(id),
      maxScale: 8,
      boundaryMargin: EdgeInsets.all(double.infinity),
      child: failed
          ? ErrorImage(isPreview: true, file: file)
          : _buildImage(context, ref),
    );
  }

  Widget _buildImage(BuildContext context, WidgetRef ref) {
    final Uint8List? cover = thumbnail;
    if (needsCover) {
      if (cover == null) return const LoadingImage(isPreview: true);
      if (cover.isEmpty) return ErrorImage(isPreview: true, file: file);
      return _memory(context, ref, cover);
    }
    if (cover != null && cover.isNotEmpty) return _memory(context, ref, cover);
    return Image(
      image: FileImageWithKey(File(file), id),
      key: ValueKey(file),
      fit: BoxFit.scaleDown,
      errorBuilder: (context, _, _) => _error(context, ref),
      frameBuilder: _frame,
    );
  }

  Widget _memory(BuildContext context, WidgetRef ref, Uint8List cover) {
    return Image.memory(
      cover,
      key: ValueKey(file),
      fit: BoxFit.scaleDown,
      errorBuilder: (context, _, _) => _error(context, ref),
      frameBuilder: _frame,
    );
  }

  Widget _error(BuildContext context, WidgetRef ref) {
    markImageFailed(ref, context, id);
    return ErrorImage(isPreview: true, file: file);
  }

  Widget _frame(
    BuildContext context,
    Widget child,
    int? frame,
    bool wasSynchronouslyLoaded,
  ) {
    if (wasSynchronouslyLoaded) return child;
    if (frame == null) child = const LoadingImage(isPreview: true);
    return AnimatedSwitcher(duration: Duration.zero, child: child);
  }
}
