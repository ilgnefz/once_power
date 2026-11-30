import 'dart:io';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../error.dart';
import '../loading.dart';

/// 预览里的 svg。
///
/// 和图片一样挂在 [InteractiveViewer] 下，放大时重绘的是矢量，不会糊。
class PreviewSvg extends StatelessWidget {
  const PreviewSvg({super.key, required this.file});

  final String file;

  @override
  Widget build(BuildContext context) {
    return InteractiveViewer(
      maxScale: 8,
      boundaryMargin: const EdgeInsets.all(double.infinity),
      child: SvgPicture.file(
        File(file),
        fit: BoxFit.scaleDown,
        placeholderBuilder: (_) => const LoadingImage(isPreview: true),
        errorBuilder: (_, _, _) => ErrorImage(isPreview: true, file: file),
      ),
    );
  }
}
