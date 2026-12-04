import 'dart:io';

import 'package:once_power/constant/text.dart';
import 'package:once_power/core/address.dart';
import 'package:once_power/enmu/map.dart';
import 'package:once_power/network/address_parse.dart';
import 'package:once_power/network/address_url.dart';
import 'package:once_power/network/client.dart';

/// 逆地理编码的一次结果：地址，或者一条能看懂的错误。
///
/// 只想发一次请求、不碰缓存的调用方（设置页的「验证」）直接用这个。
class AddressResult {
  const AddressResult.ok(String this.address) : info = null;
  const AddressResult.fail(String this.info) : address = null;

  /// 成功时的地址；失败为 null。
  final String? address;

  /// 失败原因：服务商返回的 info / message（`INVALID_USER_KEY`、
  /// `DAILY_QUERY_OVER_LIMIT`、`REQUEST_DENIED`…）或者本地的网络错误。
  /// 设置页的「验证」把它原样显示出来。
  final String? info;

  bool get isOk => address != null;
}

/// 单次请求的超时。悬停等太久很难受，超时就退回显示经纬度。
const Duration addressTimeout = Duration(seconds: 8);

/// 请求一次逆地理编码。[key] / [service] / [language] 不传就用设置里存的那一份。
///
/// 只负责「一次请求 + 选解析」，不做排队、不重试、不写缓存：重试策略和额度
/// 控制属于「什么时候取」的问题（见 `provider/address.dart`），缓存属于
/// `core/address.dart`。所以结果也不自动进缓存——设置页的「验证」用的是样例
/// 坐标，记下来反而会污染缓存。
///
/// 接口对坐标系有分歧：国内两家要火星坐标（GCJ-02），Google / OpenCage /
/// Geoapify / Nominatim 要 WGS-84，拿错会偏几百米；Rust 解析照片时两套都算
/// 好了，见 [photoCoordinate]。
Future<AddressResult> reverseGeocode({
  required double longitude,
  required double latitude,
  String? key,
  MapService? service,
  String? language,
}) async {
  final MapService target = service ?? currentMapService();
  final String? apiKey = key ?? mapKey(target);
  // 不用 Key 的服务商（Nominatim）apiKey 是 null，照样能查。
  if (target.requiresKey && apiKey == null) {
    return const AddressResult.fail('NO_KEY');
  }

  final NetResponse response = await getText(
    addressRequestUrl(
      target,
      apiKey ?? '',
      longitude,
      latitude,
      language ?? addressLanguage(),
    ),
    // Nominatim 靠 User-Agent 识别调用方，默认的 `Dart/… (dart:io)` 会被 403。
    headers: target == MapService.nominatim
        ? <String, dynamic>{HttpHeaders.userAgentHeader: AppText.userAgent}
        : null,
    receiveTimeout: addressTimeout,
  );

  if (response.error != null) return AddressResult.fail(response.error!);
  if (response.status != HttpStatus.ok) {
    // 出错时正文里通常有一句人话（`Invalid apiKey`、`REQUEST_DENIED`…），
    // 比只给一个状态码有用。
    final String reason = httpErrorMessage(response.body);
    return AddressResult.fail(
      reason.isEmpty ? 'HTTP ${response.status}' : reason,
    );
  }
  return parseAddress(target, response.body);
}
