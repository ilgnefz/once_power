import 'dart:io';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/src/rust/api/model.dart';

import 'error.dart';
import 'loading.dart';

/// 网格里的 svg。
///
/// 不用后台封面：flutter_svg 是纯 Dart 渲染，按格子大小直接画矢量，比先
/// 光栅化成位图再缩放还清楚，也不占封面队列。
class SvgView extends StatelessWidget {
  const SvgView(this.file, {super.key});

  final FileInfo file;

  @override
  Widget build(BuildContext context) {
    final Widget image = SvgPicture.file(
      File(file.path),
      fit: BoxFit.contain,
      placeholderBuilder: (_) => const LoadingImage(isPreview: false),
      errorBuilder: (_, _, _) => ErrorImage(file: file.path),
    );

    if (!file.checked) return Opacity(opacity: .5, child: image);
    return image;
  }
}
