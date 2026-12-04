import 'package:easy_localization/easy_localization.dart';
import 'package:once_power/constant/key.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/text.dart';

/// 支持的地图服务商。逆地理编码（坐标 → 地址）用的都是 Web 服务接口。
///
/// 新增一家只需要在这里加一项、在 `network/address_url.dart` 里补它的请求
/// 参数、在 `network/address_parse.dart` 里补返回解析：设置页的下拉框、各自的
/// Key 存档、「申请 Key」跳转都跟着枚举走。
enum MapService { amap, tencent, google, openCage, geoapify, nominatim }

extension MapServiceExtension on MapService {
  String get label {
    switch (this) {
      case MapService.amap:
        return tr(AppL10n.mapAmap);
      case MapService.tencent:
        return tr(AppL10n.mapTencent);
      case MapService.google:
        return tr(AppL10n.mapGoogle);
      case MapService.openCage:
        return tr(AppL10n.mapOpenCage);
      case MapService.geoapify:
        return tr(AppL10n.mapGeoapify);
      case MapService.nominatim:
        return tr(AppL10n.mapNominatim);
    }
  }

  /// 请求时用不用火星坐标（GCJ-02）。
  ///
  /// 国内两家用 GCJ-02，其余几家（OpenStreetMap 系）用 WGS-84。境外照片在
  /// Rust 里 gcj 与 wgs 相同，所以腾讯拍国外的照片也不会偏。
  bool get usesGcj {
    switch (this) {
      case MapService.amap:
      case MapService.tencent:
        return true;
      case MapService.google:
      case MapService.openCage:
      case MapService.geoapify:
      case MapService.nominatim:
        return false;
    }
  }

  /// 验证用的固定坐标：国内两家用五角场（GCJ-02），
  /// 境外四家用纽约时代广场（WGS-84）—— 两边都是各自坐标系里的真实地点。
  ({double longitude, double latitude}) get sample => usesGcj
      ? (longitude: 121.503584, latitude: 31.296426)
      : (longitude: -73.98513, latitude: 40.758896);

  /// 请求时要不要按界面语言指定返回地址的语言。
  ///
  /// 腾讯的国内与海外是同一个接口，海外尤其需要：不传默认中文，当地地名会被
  /// 翻成中文（「时代广场」），英文界面下传 `en` 才能拿到原文地名。其余几家
  /// 暂时按 IP 所在地区返回，没有可用的语言参数。
  bool get usesLanguage => this == .tencent;

  /// 语言参数的取值；不用语言的服务商返回 null。
  ///
  /// 腾讯：`cn` 中文（默认）、`en` 英文，其他语种按文档附录的两字母代码传。
  String? languageValue(String languageCode) {
    if (!usesLanguage) return null;
    return languageCode == 'zh' ? 'cn' : languageCode;
  }

  /// Nominatim 是 OpenStreetMap 的公共服务，不用 Key。
  bool get requiresKey => this != .nominatim;

  /// 存 Key 的键；不需要 Key 的服务商为 null。高德沿用旧键名，
  /// 老用户升级后已经填好的 Key 还在。
  String? get storageKey {
    switch (this) {
      case MapService.amap:
        return AppKeys.amapKey;
      case MapService.tencent:
        return AppKeys.tencentKey;
      case MapService.google:
        return AppKeys.googleKey;
      case MapService.openCage:
        return AppKeys.openCageKey;
      case MapService.geoapify:
        return AppKeys.geoapifyKey;
      case MapService.nominatim:
        return null;
    }
  }

  /// 两次请求之间至少隔多久。按各家免费额度最保守的那档来，批量查地址时不会因为超速被封
  Duration get requestInterval {
    switch (this) {
      case MapService.nominatim:
        // 使用条款要求绝对不超过每秒 1 次。
        return const Duration(milliseconds: 1100);
      case MapService.openCage:
        // 免费版 1 次/秒。
        return const Duration(milliseconds: 1100);
      case MapService.geoapify:
        // 免费版 5 次/秒。
        return const Duration(milliseconds: 250);
      case MapService.amap:
      case MapService.tencent:
      case MapService.google:
        return const Duration(milliseconds: 220);
    }
  }

  /// 「申请 Key」跳转的控制台；不需要 Key 的服务商为 null。
  String? get keyUrl {
    switch (this) {
      case MapService.amap:
        return AppText.amapKeyUrl;
      case MapService.tencent:
        return AppText.tencentKeyUrl;
      case MapService.google:
        return AppText.googleKeyUrl;
      case MapService.openCage:
        return AppText.openCageKeyUrl;
      case MapService.geoapify:
        return AppText.geoapifyKeyUrl;
      case MapService.nominatim:
        return null;
    }
  }
}
