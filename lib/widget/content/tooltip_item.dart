import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_anchored_overlay/flutter_anchored_overlay.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/core/format.dart';
import 'package:once_power/model/file.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/widget/base/tooltip.dart';

/// 鼠标停在列表行 / 网格格子上时显示的详细信息。
///
/// 只读 [FileInfo] 里已有的字段（都是扫描阶段就填好的），不额外查磁盘。
class TooltipItem extends StatelessWidget {
  const TooltipItem({
    super.key,
    required this.file,
    required this.child,
    this.waitDuration = const Duration(seconds: 1),
  });

  final FileInfo file;
  final Widget child;

  /// 悬停多久才显示；列表密集，太灵敏会一直闪，默认 1 秒。
  final Duration waitDuration;

  @override
  Widget build(BuildContext context) {
    final String group = file.group;
    final bool hasGroup = group.isNotEmpty;
    final int? capture = _capture(file);
    final VisualInfo? visual = file.visual;

    return EasyTooltip(
      placement: .down,
      waitDuration: waitDuration,
      richMessage: RichText(
        text: TextSpan(
          children: <InlineSpan>[
            richTextTooltip(
              context,
              context.tr(AppL10n.originName),
              file.fullOldName,
            ),
            richTextTooltip(
              context,
              context.tr(AppL10n.newName),
              file.fullNewName,
            ),
            richTextTooltip(context, context.tr(AppL10n.folder), file.folder),
            richTextTooltip(
              context,
              context.tr(AppL10n.created),
              formatDateTime(file.created?.toInt()),
            ),
            richTextTooltip(
              context,
              context.tr(AppL10n.modified),
              formatDateTime(file.modified?.toInt()),
            ),
            richTextTooltip(
              context,
              context.tr(AppL10n.accessed),
              formatDateTime(file.accessed?.toInt()),
            ),
            if (capture != null)
              richTextTooltip(
                context,
                context.tr(AppL10n.captured),
                // EXIF 墙上时间按 UTC 存的，见 formatDateTime 的说明。
                formatDateTime(capture, utc: true),
              ),
            if (visual != null && visual.width > 0 && visual.height > 0)
              richTextTooltip(
                context,
                context.tr(AppL10n.resolution),
                '${visual.width} x ${visual.height}',
              ),
            richTextTooltip(
              context,
              context.tr(AppL10n.fileSize),
              formatFileSize(file.size),
              !hasGroup,
            ),
            if (hasGroup)
              richTextTooltip(
                context,
                context.tr(AppL10n.contentGroup),
                group,
                true,
              ),
          ],
        ),
      ),
      child: child,
    );
  }

  /// 拍摄时间只存在于照片 / 视频的 meta 里，音频没有。
  int? _capture(FileInfo file) {
    final MetaInfo? meta = file.meta;
    if (meta is MetaInfo_Photo) return meta.photo.capture?.toInt();
    if (meta is MetaInfo_Video) return meta.video.capture?.toInt();
    return null;
  }
}
