import 'package:once_power/constant/text.dart';
import 'package:once_power/enmu/map.dart';

/// 各家逆地理编码的请求 URL。
///
/// 参数写法完全不一样：坐标顺序（高德经度在前、腾讯纬度在前）、Key 的参数名
/// （`key` / `apiKey`）、额外参数（`get_poi` / `no_annotations` / `limit`）。
/// 全按各家文档写死在这里；新增一家在 [MapService] 加一项，这里会因 switch
/// 不穷尽而编译报错，正好提醒补上。
///
/// 坐标按文档里的小数写法直接拼：`Uri.replace(queryParameters:)` 会把逗号转成
/// `%2C`，虽然多数网关会解码，但没必要在参数格式上赌。
Uri addressRequestUrl(
  MapService service,
  String apiKey,
  double longitude,
  double latitude,
  String language,
) {
  final String key = Uri.encodeQueryComponent(apiKey);
  switch (service) {
    case MapService.amap:
      // 经度在前。
      return Uri.parse(
        '${AppText.amapRegeoUrl}?location=$longitude,$latitude&key=$key',
      );
    case MapService.tencent:
      // 纬度在前；get_poi=0 只要地址，不要周边 POI，返回体小一半。
      // 海外坐标同样走这个地址（见产品文档的 Overseas/Geocoder）：那里
      // language 是正式参数，不传默认中文，`en` 才是当地原文。
      final String? lang = service.languageValue(language);
      return Uri.parse(
        '${AppText.tencentGeocoderUrl}?location=$latitude,$longitude'
        '&key=$key&get_poi=0${lang == null ? '' : '&language=$lang'}',
      );
    case MapService.google:
      return Uri.parse(
        '${AppText.googleGeocodeUrl}?latlng=$latitude,$longitude&key=$key',
      );
    case MapService.openCage:
      // q 用「纬度,经度」；no_annotations=1 省掉一大堆用不上的附加信息。
      return Uri.parse(
        '${AppText.openCageUrl}?q=$latitude,$longitude&key=$key'
        '&limit=1&no_annotations=1',
      );
    case MapService.geoapify:
      return Uri.parse(
        '${AppText.geoapifyReverseUrl}?lat=$latitude&lon=$longitude'
        '&apiKey=$key&limit=1',
      );
    case MapService.nominatim:
      // 免 Key；zoom=18 要门牌级，addressdetails 留着备用。
      return Uri.parse(
        '${AppText.nominatimReverseUrl}?format=jsonv2'
        '&lat=$latitude&lon=$longitude&zoom=18&addressdetails=1',
      );
  }
}
