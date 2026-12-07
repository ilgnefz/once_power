import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/provider/image.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/widget/content/image.dart';

import 'error.dart';
import 'loading.dart';

/// 网格里的 avif。
///
/// Flutter 自带的 Image 读不了 avif，交给 `flutter_avif` 的 `FileAvifImage`：
/// 解码走原生 libavif（Windows 上是随包带的 flutter_avif.dll），和 svg 一样
/// 直接渲染，不进封面队列 —— 预览和网格共用同一份解码结果，不用先光栅化
/// 成 640 的封面。
///
/// 注意这个 provider 不支持按目标宽度解码（构造器的 cacheWidth 没接到原生
/// 解码参数上），每次都是整张解开，超大 avif 会比较吃内存；Flutter 的图片
/// 缓存超预算时会自己淘汰。
class AvifView extends ConsumerWidget {
  const AvifView(this.file, {super.key});

  final FileInfo file;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool failed = ref.watch(
      imageFailuresProvider.select((Set<String> ids) => ids.contains(file.id)),
    );
    final Widget image = failed
        ? ErrorImage(file: file.path)
        : Image(
            image: FileAvifImageWithKey(File(file.path), file.id),
            fit: BoxFit.contain,
            gaplessPlayback: true,
            errorBuilder: (context, _, _) {
              markImageFailed(ref, context, file.id);
              return ErrorImage(file: file.path);
            },
            frameBuilder: (_, child, frame, wasSynchronouslyLoaded) {
              if (wasSynchronouslyLoaded) return child;
              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: frame != null
                    ? child
                    : const LoadingImage(isPreview: false),
              );
            },
          );

    if (!file.checked) return Opacity(opacity: .5, child: image);
    return image;
  }
}
