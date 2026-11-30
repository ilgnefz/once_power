import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/core/dialog.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/widget/base/icon.dart';

import 'error.dart';
import 'loading.dart';

class VideoView extends ConsumerWidget {
  const VideoView(this.file, {super.key});

  final FileInfo file;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Uint8List? thumbnail = file.visual?.thumbnail;
    if (thumbnail == null) return const LoadingImage(isPreview: false);

    final Widget image = thumbnail.isEmpty
        ? ErrorImage(file: file.path)
        : ColoredBox(
            color: Colors.black,
            child: Stack(
              fit: StackFit.expand,
              alignment: Alignment.center,
              children: [
                Image.memory(
                  thumbnail,
                  fit: BoxFit.contain,
                  cacheWidth:
                      (AppNumber.gridCellWidth *
                              MediaQuery.devicePixelRatioOf(context))
                          .round(),
                  gaplessPlayback: true,
                ),
                Positioned(
                  bottom: 2,
                  right: 2,
                  child: ClickIcon(
                    icon: Icons.play_circle_fill_rounded,
                    color: Colors.white,
                    size: 28,
                    iconSize: 24,
                    onPressed: () => showPreviewView(context, file.path),
                  ),
                ),
              ],
            ),
          );

    if (!file.checked) return Opacity(opacity: .5, child: image);
    return image;
  }
}
