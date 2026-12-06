import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/core/dialog.dart';
import 'package:once_power/provider/thumbnail.dart';
import 'package:once_power/provider/value.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/widget/base/icon.dart';

import 'error.dart';
import 'loading.dart';

class VideoView extends ConsumerWidget {
  const VideoView(this.file, {super.key});

  final FileInfo file;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 只订阅自己这一条：一张封面落地只重建这一格，不用整份文件列表重建
    // （生成队列每出一张就重刷整个网格的话，滚动会明显卡）。
    final Uint8List? bytes = ref.watch(
      videoThumbnailsProvider.select(
        (Map<String, Uint8List> all) => all[file.id],
      ),
    );
    final Uint8List? thumbnail = bytes ?? file.visual?.thumbnail;
    final int cellWidth = ref.watch(viewImageWidthProvider);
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
                      (cellWidth * MediaQuery.devicePixelRatioOf(context))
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
