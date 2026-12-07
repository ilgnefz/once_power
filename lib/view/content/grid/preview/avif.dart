import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/provider/image.dart';
import 'package:once_power/widget/content/image.dart';

import '../error.dart';
import '../loading.dart';

/// 预览里的 avif。
///
/// 直接用 `FileAvifImageWithKey` 解整张、挂在 [InteractiveViewer] 下，所以放大到
/// 8 倍也还是原图，不会像后台封面那样糊。
class PreviewAvif extends ConsumerWidget {
  const PreviewAvif({super.key, required this.id, required this.file});

  final String id;
  final String file;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool failed = ref.watch(
      imageFailuresProvider.select((Set<String> ids) => ids.contains(id)),
    );
    return InteractiveViewer(
      maxScale: 8,
      boundaryMargin: const EdgeInsets.all(double.infinity),
      child: failed
          ? ErrorImage(isPreview: true, file: file)
          : Image(
              image: FileAvifImageWithKey(File(file), id),
              key: ValueKey(file),
              fit: BoxFit.scaleDown,
              errorBuilder: (context, _, _) {
                markImageFailed(ref, context, id);
                return ErrorImage(isPreview: true, file: file);
              },
              frameBuilder: (_, child, frame, wasSynchronouslyLoaded) {
                if (wasSynchronouslyLoaded) return child;
                if (frame == null) child = const LoadingImage(isPreview: true);
                return AnimatedSwitcher(duration: Duration.zero, child: child);
              },
            ),
    );
  }
}
