import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/provider/image.dart';

import '../error.dart';
import '../loading.dart';

/// 预览里的 svg。
///
/// 和图片一样挂在 [InteractiveViewer] 下，放大时重绘的是矢量，不会糊。
class PreviewSvg extends ConsumerWidget {
  const PreviewSvg({super.key, required this.id, required this.file});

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
          : SvgPicture.file(
              File(file),
              fit: BoxFit.scaleDown,
              placeholderBuilder: (_) => const LoadingImage(isPreview: true),
              errorBuilder: (context, _, _) {
                markImageFailed(ref, context, id);
                return ErrorImage(isPreview: true, file: file);
              },
            ),
    );
  }
}
