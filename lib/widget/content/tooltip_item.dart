import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/core/address.dart';
import 'package:once_power/core/format.dart';
import 'package:once_power/model/file.dart';
import 'package:once_power/provider/address.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/widget/base/tooltip.dart';

/// 鼠标停在列表行 / 网格格子上时显示的详细信息。
///
/// 只读 [FileInfo] 里已有的字段（都是扫描阶段就填好的），不额外查磁盘。
/// 唯一的例外是「位置」：有 Key 且这个坐标还没查过时，弹出来的这一刻才发
/// 一次逆地理编码请求（见 [addressLookupProvider]）。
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
    return EasyTooltip(
      placement: .down,
      waitDuration: waitDuration,
      // 内容包一层 Consumer：地址查回来时不用等下一次悬停，当前这个气泡
      // 自己就会把经纬度换成地址。
      richMessage: Consumer(
        builder: (BuildContext context, WidgetRef ref, Widget? child) =>
            _content(context, ref),
      ),
      child: child,
    );
  }

  Widget _content(BuildContext context, WidgetRef ref) {
    final String group = file.group;
    final bool hasGroup = group.isNotEmpty;
    final int? capture = _capture(file);
    final PhotoMetaInfo? photo = _photo(file);
    final ({double latitude, double longitude})? coordinate = photo == null
        ? null
        : _coordinate(photo);
    final String? address = _address(ref, photo);
    final VisualInfo? visual = file.visual;

    // 有坐标但还没地址：用户正看着这个文件，正好是查它的时机。
    // 请求放在下一帧 —— 这里还在 build，入队会改动 provider 状态。
    if (address == null && photo != null) {
      final AddressLookup lookup = ref.read(addressLookupProvider.notifier);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        lookup.request(photo);
      });
    }

    return RichText(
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
          // 坐标一直显示（有人就是按经纬度定位）；查到地址再在上面补一行，
          // 没填 Key 或者查不到时和以前一样只有坐标。
          if (coordinate != null && address != null)
            richTextTooltip(context, context.tr(AppL10n.address), address),
          if (coordinate != null)
            richTextTooltip(
              context,
              context.tr(AppL10n.coordinate),
              '${coordinate.latitude.toStringAsFixed(6)}, '
              '${coordinate.longitude.toStringAsFixed(6)}',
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
    );
  }

  /// 相机信息只在照片 / 视频的 meta 里，音频没有。
  PhotoMetaInfo? _photo(FileInfo file) {
    final MetaInfo? meta = file.meta;
    return meta is MetaInfo_Photo ? meta.photo : null;
  }

  /// 拍摄时间只存在于照片 / 视频的 meta 里，音频没有。
  int? _capture(FileInfo file) {
    final MetaInfo? meta = file.meta;
    if (meta is MetaInfo_Photo) return meta.photo.capture?.toInt();
    if (meta is MetaInfo_Video) return meta.video.capture?.toInt();
    return null;
  }

  /// 已缓存的地名。
  ///
  /// 键用「当前服务商各自那套坐标」——国内两家 GCJ-02，OpenStreetMap 系
  /// WGS-84，见 [photoCoordinate]。拿错坐标系问出来的地址会偏几百米。
  String? _address(WidgetRef ref, PhotoMetaInfo? photo) {
    if (photo == null) return null;
    final ({double longitude, double latitude})? point = photoCoordinate(photo);
    if (point == null) return null;
    return ref.watch(addressLookupProvider)[coordinateKey(
      point.longitude,
      point.latitude,
    )];
  }

  /// GPS 坐标只在照片的 EXIF 里；用 WGS-84（Google / OSM 那套），
  /// EXIF 缺 ref 或数值越界时 Rust 侧已经丢掉，这里拿到 null 就不显示。
  ({double latitude, double longitude})? _coordinate(PhotoMetaInfo photo) {
    final double? latitude = photo.latitude;
    final double? longitude = photo.longitude;
    if (latitude == null || longitude == null) return null;
    return (latitude: latitude, longitude: longitude);
  }
}
