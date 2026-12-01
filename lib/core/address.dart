import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:once_power/config/language.dart';
import 'package:once_power/constant/key.dart';
import 'package:once_power/constant/text.dart';
import 'package:once_power/core/app_dir.dart';
import 'package:once_power/enmu/map.dart';
import 'package:once_power/service/storage.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:path/path.dart' as p;

/// 逆地理编码：坐标 → 文字地址。
///
/// 只做「一次请求 + 一张缓存表」，什么时候请求由调用方决定（见
/// `provider/address.dart`）—— 这个文件不排队、不重试，重试策略和额度
/// 控制都属于「什么时候取」的问题。
///
/// 接口对坐标系有分歧：国内两家要火星坐标（GCJ-02），Google / OpenCage /
/// Geoapify / Nominatim 要 WGS-84，拿错会偏几百米；Rust 解析照片时两套都算
/// 好了，见 [photoCoordinate]。
///
/// 腾讯的国内与海外是同一个接口，且会按 `language` 返回对应语言的地址，
/// 所以它的缓存多一层语言（`tencent|zh|坐标`），切界面语言不会拿到旧措辞。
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

/// 缓存上限：一个地点一条。各家免费额度按天/按月重置，多留一些不心疼，
/// 但也不能让配置无限变大。所有服务商共用这个上限。
const int addressCacheLimit = 800;

/// 已经查到的地址，键是 [addressCacheKey]（服务商 + 坐标）。
///
/// 落盘在软件目录的 `caches/address.json`（装在 Program Files 里时退回
/// `%LOCALAPPDATA%\OncePower\caches`），和日志一样放在用户找得到的地方。
///
/// 全局单例而不是塞进 provider 的原因：[cachedAddress] 要在生成文件名时同步
/// 读取（`advanceAddName` 不是异步的），拿不到 Ref。
final Map<String, String> addressCache = _restore();

/// 已缓存地址的坐标键。保留 6 位小数（约 0.1 米），同一地点不会因为末位
/// 抖动被当成两个坐标各请求一次。
String coordinateKey(double longitude, double latitude) =>
    '${longitude.toStringAsFixed(6)},${latitude.toStringAsFixed(6)}';

/// 缓存里的一条。带上服务商：同一坐标换一家查出来的措辞不一样，
/// 两份各自留着，切回旧服务商时也不用重新请求。
///
/// 会因语言变措辞的服务商（腾讯）再带一层语言：同一个地方在中文界面是
/// 「时代广场」，英文界面是 `Times Square`，两份都要留着。
String addressCacheKey(
  MapService service,
  String coordinate, {
  String? language,
}) {
  final String lang = service.usesLanguage
      ? (language ?? addressLanguage())
      : '';
  final String prefix = lang.isEmpty
      ? service.name
      : '${service.name}$_cacheSeparator$lang';
  return '$prefix$_cacheSeparator$coordinate';
}

const String _cacheSeparator = '|';

/// 请求地址时用的语言：软件当前界面语言。
String addressLanguage() => LanguageConfig.currentLanguageCode;

/// 某个服务商已经缓存的全部地址（坐标 → 地址）。
///
/// provider 起底和换服务商时用：它要在内存里维护「当前服务商 + 当前语言」
/// 的一份，前缀怎么拼只留在这一个文件里。
Map<String, String> cachedAddresses(MapService service, {String? language}) {
  // 坐标留空就只剩前缀（`amap|` / `tencent|zh|`），正好用来筛这一层。
  final String prefix = addressCacheKey(service, '', language: language);
  return <String, String>{
    for (final MapEntry<String, String> entry in addressCache.entries)
      if (entry.key.startsWith(prefix))
        entry.key.substring(prefix.length): entry.value,
  };
}

/// 设置里选的地图服务商。
MapService currentMapService() {
  final String? name = StorageService.getString(AppKeys.mapService);
  for (final MapService service in MapService.values) {
    if (service.name == name) return service;
  }
  // 没设置过（或存档里是已经删掉的服务商）：默认高德，老用户的 Key 就在它名下。
  return MapService.amap;
}

/// 记住用户选的服务商。
Future<void> saveMapService(MapService service) =>
    StorageService.setString(AppKeys.mapService, service.name);

/// 照片请求逆地理编码时用的坐标（GCJ-02）；没有 GPS 的照片返回 null。
({double longitude, double latitude})? gcjCoordinate(PhotoMetaInfo photo) {
  final double? longitude = photo.gcjLongitude;
  final double? latitude = photo.gcjLatitude;
  if (longitude == null || latitude == null) return null;
  return (longitude: longitude, latitude: latitude);
}

/// 某家服务商该用的坐标：国内两家要 GCJ-02，其余几家要 WGS-84。
///
/// 拿火星坐标去问 OpenStreetMap 会偏三四百米（问到的可能是隔壁小区），
/// 反过来拿 WGS 问高德也一样，所以按服务商分工，而不是一律用 gcj。
({double longitude, double latitude})? photoCoordinate(
  PhotoMetaInfo photo, {
  MapService? service,
}) {
  final MapService target = service ?? currentMapService();
  if (target.usesGcj) return gcjCoordinate(photo);
  final double? longitude = photo.longitude;
  final double? latitude = photo.latitude;
  if (longitude == null || latitude == null) return null;
  return (longitude: longitude, latitude: latitude);
}

/// 照片坐标对应的地址；还没查过返回 null。
///
/// 同步、只读缓存：文件名生成是同步的，不能在这里发请求。
String? cachedAddress(
  PhotoMetaInfo photo, {
  MapService? service,
  String? language,
}) {
  final MapService target = service ?? currentMapService();
  final ({double longitude, double latitude})? point = photoCoordinate(
    photo,
    service: target,
  );
  if (point == null) return null;
  return addressCache[addressCacheKey(
    target,
    coordinateKey(point.longitude, point.latitude),
    language: language,
  )];
}

/// 记住一条地址，顺带落盘（延迟写，批量解析时不会一条一次写文件）。
void rememberAddress(
  MapService service,
  String coordinate,
  String address, {
  String? language,
}) {
  final String key = addressCacheKey(service, coordinate, language: language);
  addressCache[key] = address;
  if (addressCache.length > addressCacheLimit) {
    // LinkedHashMap 保持插入顺序，先来的先淘汰。
    addressCache.remove(addressCache.keys.first);
  }
  _saveTimer?.cancel();
  _saveTimer = Timer(const Duration(seconds: 2), saveAddressCache);
}

/// 立即写盘。清空缓存、应用退出前用它把延迟写收尾。
Future<void> saveAddressCache() async {
  _saveTimer?.cancel();
  _saveTimer = null;
  await _writeCache(addressCache);
}

/// 退出前调用：只有还没落盘的延迟写才真正写文件。
///
/// 从不查地址的用户（没填 Key）不会因为退出就凭空多出一个空的
/// `caches/address.json`。
Future<void> flushAddressCache() async {
  if (_saveTimer == null) return;
  await saveAddressCache();
}

/// 地址缓存文件：软件目录下的 `caches/address.json`。
///
/// 两处目录都写不进去时返回 null：本次运行只在内存里缓存，不落盘 —— 地址
/// 丢了只是多请求几次，不值得为此打断重命名。
File? _cacheFile() {
  final File? cached = _resolvedCacheFile;
  if (cached != null) return cached;
  final Directory? dir = writableAppDataDirectory(
    _cacheDir,
    probeName: '.once-power-cache-probe',
  );
  if (dir == null) return null;
  return _resolvedCacheFile = File(p.join(dir.path, _cacheFileName));
}

const String _cacheDir = 'caches';
const String _cacheFileName = 'address.json';
File? _resolvedCacheFile;

Future<void> _writeCache(Map<String, String> cache) async {
  final File? file = _cacheFile();
  if (file == null) return;
  try {
    // 用户手动删掉 caches 目录后还能重新写出来。
    await file.parent.create(recursive: true);
    await file.writeAsString(jsonEncode(cache), flush: true);
  } catch (_) {
    // 盘满 / 没权限：缓存丢了只是多请求几次，不打断重命名。
  }
}

Timer? _saveTimer;

/// 某个服务商填的 Key；没填或只有空白返回 null。
String? mapKey([MapService? service]) {
  final MapService target = service ?? currentMapService();
  final String? key = target.storageKey;
  if (key == null) return null;
  final String value = (StorageService.getString(key) ?? '').trim();
  return value.isEmpty ? null : value;
}

/// 这家服务商现在能不能查：不用 Key 的（Nominatim）永远能查。
bool hasMapKey([MapService? service]) {
  final MapService target = service ?? currentMapService();
  return !target.requiresKey || mapKey(target) != null;
}

/// 请求一次逆地理编码。[key] / [service] / [language] 不传就用设置里存的那一份。
///
/// 结果不自动进缓存：由调用方决定要不要记（设置页的「验证」用的是样例坐标，
/// 记下来反而会污染缓存）。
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

  // 坐标按文档里的写法直接用逗号拼：`Uri.replace(queryParameters:)` 会把
  // 逗号转成 `%2C`，虽然多数网关会解码，但没必要在参数格式上赌。
  final Uri uri = _requestUrl(
    target,
    apiKey ?? '',
    longitude,
    latitude,
    language ?? addressLanguage(),
  );

  final HttpClient client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 5);
  try {
    final HttpClientRequest request = await client.getUrl(uri);
    // Nominatim 靠 User-Agent 识别调用方，默认的 `Dart/… (dart:io)` 会被 403。
    if (target == MapService.nominatim) {
      request.headers.set(HttpHeaders.userAgentHeader, AppText.userAgent);
    }
    final HttpClientResponse response = await request.close().timeout(
      addressTimeout,
    );
    final String body = await response.transform(utf8.decoder).join();
    if (response.statusCode != HttpStatus.ok) {
      // 出错时正文里通常有一句人话（`Invalid apiKey`、`REQUEST_DENIED`…），
      // 比只给一个状态码有用。
      final String reason = _httpError(body);
      return AddressResult.fail(
        reason.isEmpty ? 'HTTP ${response.statusCode}' : reason,
      );
    }
    return _parse(target, body);
  } on TimeoutException {
    return const AddressResult.fail('TIMEOUT');
  } catch (error) {
    return AddressResult.fail('$error');
  } finally {
    // 一次性请求，连接不复用。
    client.close(force: true);
  }
}

/// 各家参数的写法都不一样：坐标顺序、Key 的参数名、要不要额外参数。
Uri _requestUrl(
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

/// 按服务商选解析。各家的成功标志和字段名完全不同，分开写比塞进一个
/// if-else 好读。
AddressResult _parse(MapService service, String body) {
  switch (service) {
    case MapService.amap:
      return _parseAmap(body);
    case MapService.tencent:
      return _parseTencent(body);
    case MapService.google:
      return _parseGoogle(body);
    case MapService.openCage:
      return _parseOpenCage(body);
    case MapService.geoapify:
      return _parseGeoapify(body);
    case MapService.nominatim:
      return _parseNominatim(body);
  }
}

/// 解析高德的返回。
///
/// 没有查到地址时 `formatted_address` 是空数组而不是字符串（和
/// `province` 一样），不能直接当 String 用。
AddressResult _parseAmap(String body) {
  final Object? data = _decode(body);
  if (data is! Map<String, dynamic>) {
    return const AddressResult.fail('BAD_RESPONSE');
  }
  final Object? status = data['status'];
  if (status != '1' && status != 1) {
    return AddressResult.fail(_text(data['info']) ?? 'ERROR');
  }
  final Object? regeocode = data['regeocode'];
  final String? address = regeocode is Map
      ? _text(regeocode['formatted_address'])
      : null;
  if (address == null) return const AddressResult.fail('NO_ADDRESS');
  return AddressResult.ok(address);
}

/// 解析腾讯的返回。
///
/// `status` 是数字（0 正常），错误说明在 `message` 里（`key格式错误` 之类）。
/// 地址优先用 `result.address`（完整到门牌），没有再退 `formatted_addresses`
/// 的 recommend / rough —— 偏远地区这两项可能是空串。
AddressResult _parseTencent(String body) {
  final Object? data = _decode(body);
  if (data is! Map<String, dynamic>) {
    return const AddressResult.fail('BAD_RESPONSE');
  }
  final Object? status = data['status'];
  if (!(status == 0 || status == '0')) {
    return AddressResult.fail(_text(data['message']) ?? '${status ?? 'ERROR'}');
  }
  final Object? result = data['result'];
  if (result is! Map) return const AddressResult.fail('BAD_RESPONSE');
  final Object? formatted = result['formatted_addresses'];
  final String? address =
      _text(result['address']) ??
      (formatted is Map ? _text(formatted['recommend']) : null) ??
      (formatted is Map ? _text(formatted['rough']) : null);
  if (address == null) return const AddressResult.fail('NO_ADDRESS');
  return AddressResult.ok(address);
}

/// 解析谷歌。`status` 是字符串，成功是 `OK`，地址在 `results[0]`。
AddressResult _parseGoogle(String body) {
  final Object? data = _decode(body);
  if (data is! Map<String, dynamic>) {
    return const AddressResult.fail('BAD_RESPONSE');
  }
  final Object? status = data['status'];
  if (status != 'OK') {
    return AddressResult.fail(
      _text(data['error_message']) ?? _text(status) ?? 'ERROR',
    );
  }
  final String? address = _firstField(data['results'], 'formatted_address');
  if (address == null) return const AddressResult.fail('NO_ADDRESS');
  return AddressResult.ok(address);
}

/// 解析 OpenCage。状态在 `status.code`（200 正常），地址在 `results[0].formatted`。
AddressResult _parseOpenCage(String body) {
  final Object? data = _decode(body);
  if (data is! Map<String, dynamic>) {
    return const AddressResult.fail('BAD_RESPONSE');
  }
  final Object? status = data['status'];
  final Object? code = status is Map ? status['code'] : null;
  if (code is num && code != 200) {
    final String? message = status is Map ? _text(status['message']) : null;
    return AddressResult.fail(message ?? 'HTTP ${code.toInt()}');
  }
  final String? address = _firstField(data['results'], 'formatted');
  if (address == null) return const AddressResult.fail('NO_ADDRESS');
  return AddressResult.ok(address);
}

/// 解析 Geoapify。返回的是 GeoJSON，地址在 `features[0].properties.formatted`；
/// 没查到是空数组，Key 有问题时正文里是 `message`。
AddressResult _parseGeoapify(String body) {
  final Object? data = _decode(body);
  if (data is! Map<String, dynamic>) {
    return const AddressResult.fail('BAD_RESPONSE');
  }
  final String? address = _firstField(data['features'], 'formatted');
  if (address != null) return AddressResult.ok(address);
  return AddressResult.fail(
    _text(data['message']) ?? _text(data['error']) ?? 'NO_ADDRESS',
  );
}

/// 解析 Nominatim。地址就是 `display_name`，没查到是 `{"error":"Unable to geocode"}`。
AddressResult _parseNominatim(String body) {
  final Object? data = _decode(body);
  if (data is! Map<String, dynamic>) {
    return const AddressResult.fail('BAD_RESPONSE');
  }
  final String? error = _text(data['error']);
  if (error != null) return AddressResult.fail(error);
  final String? address = _text(data['display_name']);
  if (address == null) return const AddressResult.fail('NO_ADDRESS');
  return AddressResult.ok(address);
}

/// 取数组第一项里的一个字符串字段。
///
/// 谷歌 / OpenCage 的成功结果都是「数组里第一项」，Geoapify 是 GeoJSON 的
/// `properties`，字段名不同但形状一样，共用这一小段。
String? _firstField(Object? list, String field) {
  if (list is! List || list.isEmpty) return null;
  final Object? first = list.first;
  if (first is! Map) return null;
  // Geoapify 的地址在 properties 里，其他两家直接在对象上。
  final Object? nested = first['properties'];
  return _text(first[field]) ?? (nested is Map ? _text(nested[field]) : null);
}

/// 从错误响应里挖一句人话：`Invalid apiKey`、`REQUEST_DENIED`…
String _httpError(String body) {
  final Object? data = _decode(body);
  if (data is! Map) return '';
  for (final String field in ['message', 'error_message', 'error', 'info']) {
    final String? text = _text(data[field]);
    if (text != null) return text;
  }
  // OpenCage 把说明放在 status.message 里。
  final Object? status = data['status'];
  if (status is Map) {
    final String? text = _text(status['message']);
    if (text != null) return text;
  }
  return '';
}

Object? _decode(String body) {
  try {
    return jsonDecode(body);
  } catch (_) {
    return null;
  }
}

/// 接口里「没有」的统一写法是空字符串或空数组，都当没取到。
String? _text(Object? value) {
  if (value is! String) return null;
  final String text = value.trim();
  return text.isEmpty ? null : text;
}

Map<String, String> _restore() {
  final File? file = _cacheFile();
  if (file != null && file.existsSync()) {
    try {
      return _decodeCache(file.readAsStringSync());
    } catch (_) {
      // 读不出来当空的：缓存丢了只是多请求几次。
      return <String, String>{};
    }
  }
  // 旧版本把地址存在 SharedPreferences 的 `amapAddress` 键里：搬到文件，
  // 搬完删掉旧键，只搬一次。
  return _migrateLegacyCache();
}

/// 把老版本存在 SharedPreferences 里的那一份搬进文件。
Map<String, String> _migrateLegacyCache() {
  final String? raw = StorageService.getString(AppKeys.amapAddress);
  if (raw == null || raw.isEmpty) return <String, String>{};
  final Map<String, String> cache = _decodeCache(raw);
  // 写成功了才删旧键：写盘失败（只读盘）时保留存档，下次启动再试。
  if (cache.isNotEmpty && _writeCacheSync(cache)) {
    unawaited(StorageService.remove(AppKeys.amapAddress));
  }
  return cache;
}

/// 同步写，只在启动迁移时用：迁移要先落盘再删旧键，不能和异步写抢顺序。
bool _writeCacheSync(Map<String, String> cache) {
  final File? file = _cacheFile();
  if (file == null) return false;
  try {
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(jsonEncode(cache), flush: true);
    return true;
  } catch (_) {
    return false;
  }
}

Map<String, String> _decodeCache(String raw) {
  try {
    final Object? json = jsonDecode(raw);
    if (json is! Map<String, dynamic>) return <String, String>{};
    final Map<String, String> cache = <String, String>{};
    for (final MapEntry<String, dynamic> entry in json.entries) {
      final Object? value = entry.value;
      if (value is String) cache[_migrateKey(entry.key)] = value;
    }
    return cache;
  } catch (_) {
    return <String, String>{};
  }
}

/// 老版本的键没有语言段：最早的只有坐标（那时只有高德），后来是
/// `服务商|坐标`。都补成中文层 —— 那时候腾讯返回的只有中文，缓存继续能用。
String _migrateKey(String key) {
  final List<String> parts = key.split(_cacheSeparator);
  if (parts.length > 2) return key;
  final String coordinate = parts.last;
  final MapService service = parts.length == 1
      ? MapService.amap
      : MapService.values.firstWhere(
          (MapService value) => value.name == parts.first,
          orElse: () => MapService.amap,
        );
  return addressCacheKey(service, coordinate, language: 'zh');
}
