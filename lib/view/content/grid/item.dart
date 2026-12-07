import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/model/file.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/view/content/grid/avif.dart';
import 'package:once_power/view/content/grid/image.dart';
import 'package:once_power/view/content/grid/svg.dart';
import 'package:once_power/view/content/grid/video.dart';
import 'package:once_power/widget/base/text.dart';
import 'package:once_power/widget/content/tooltip_item.dart';

class ContentGridItem extends ConsumerWidget {
  const ContentGridItem({super.key, required this.file});

  final FileInfo file;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ThemeData theme = Theme.of(context);
    TextStyle textStyle = theme.textTheme.labelLarge!.copyWith(fontSize: 13);
    return TooltipItem(
      file: file,
      child: Hero(
        tag: file.id,
        createRectTween: (Rect? begin, Rect? end) =>
            RectTween(begin: begin, end: end),
        child: Column(
          mainAxisSize: .max,
          // 旧版网格这里留了 4px：图片和文件名之间要有一道缝，否则文字贴图太紧。
          spacing: AppNumber.spaceSmall,
          children: [
            Expanded(
              child: Center(
                child: Builder(
                  builder: (BuildContext context) {
                    if (file.fileType == FileType.video) return VideoView(file);
                    if (file.isSvg) return SvgView(file);
                    if (file.isAvif) return AvifView(file);
                    return ImageView(file);
                  },
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(
                left: AppNumber.spaceSmall,
                right: AppNumber.spaceSmall,
                bottom: AppNumber.spaceSmall,
              ),
              child: EasyAdvanceRichText(
                TextSpan(
                  children: <InlineSpan>[
                    TextSpan(
                      text: file.newName,
                      style: textStyle.copyWith(
                        color: file.name == file.newName
                            ? Colors.grey
                            : theme.colorScheme.primary,
                      ),
                    ),
                    if (file.newExt.isNotEmpty)
                      TextSpan(
                        text: '.${file.newExt}',
                        style: textStyle.copyWith(
                          color: file.ext == file.newExt
                              ? Colors.grey
                              : theme.colorScheme.primary,
                        ),
                      ),
                  ],
                ),
                maxLines: 2,
                textAlign: .center,
                style: textStyle.copyWith(
                  color: file.name == file.newName
                      ? Colors.grey
                      : theme.colorScheme.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
