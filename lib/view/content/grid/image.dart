import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/model/file.dart';
import 'package:once_power/provider/image.dart';
import 'package:once_power/provider/value.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/widget/content/image.dart';

import 'error.dart';
import 'loading.dart';

class ImageView extends ConsumerWidget {
  const ImageView(this.file, {super.key});

  final FileInfo file;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Widget image = _buildImage(
      context,
      ref,
      ref.watch(viewImageWidthProvider),
    );
    if (!file.checked) return Opacity(opacity: .5, child: image);
    return image;
  }

  Widget _buildImage(BuildContext context, WidgetRef ref, int cellWidth) {
    if (ref.watch(
      imageFailuresProvider.select((Set<String> ids) => ids.contains(file.id)),
    )) {
      return ErrorImage(file: file.path);
    }
    final int width = (cellWidth * MediaQuery.devicePixelRatioOf(context))
        .round();
    // psd 这类 Flutter 解不了的格式，封面由后台队列（Rust 解码）写好，
    // 三态和 VideoView 一致：null 是还没生成（显示加载中），空字节才是失败。
    // 不能把「还没生成」落到 FileImage 上 —— 那次必然解码失败，会先闪一张错误图。
    if (file.needsCover) {
      final Uint8List? thumbnail = file.visual?.thumbnail;
      if (thumbnail == null) return const LoadingImage(isPreview: false);
      if (thumbnail.isEmpty) return ErrorImage(file: file.path);
      return Image.memory(
        thumbnail,
        fit: BoxFit.contain,
        cacheWidth: width,
        gaplessPlayback: true,
        errorBuilder: (context, _, _) => _error(context, ref),
        frameBuilder: _frame,
      );
    }

    return Image(
      image: ResizeImage(
        FileImageWithKey(File(file.path), file.id),
        width: width,
      ),
      fit: BoxFit.contain,
      gaplessPlayback: true,
      errorBuilder: (context, _, _) => _error(context, ref),
      frameBuilder: _frame,
    );
  }

  Widget _error(BuildContext context, WidgetRef ref) {
    markImageFailed(ref, context, file.id);
    return ErrorImage(file: file.path);
  }

  Widget _frame(
    BuildContext _,
    Widget child,
    int? frame,
    bool wasSynchronouslyLoaded,
  ) {
    if (wasSynchronouslyLoaded) return child;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: frame != null ? child : const LoadingImage(isPreview: false),
    );
  }
}
