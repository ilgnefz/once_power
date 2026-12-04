import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:once_power/config/language.dart';
import 'package:once_power/constant/key.dart';
import 'package:once_power/core/app_dir.dart';
import 'package:once_power/enmu/map.dart';
import 'package:once_power/service/storage.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:path/path.dart' as p;

/// 地址的**本地**部分：一张缓存表 + 坐标 / 服务商怎么选。
///
/// 不发请求、不排队、不重试——那些在 `network/address.dart`（一次请求）和
/// `provider/address.dart`（什么时候取、串行 + 间隔、失败不重试）。
///
/// 缓存键带上服务商和语言：同一坐标换一家查出来的措辞不一样，同一个地方在
/// 中文界面是「时代广场」、英文界面是 `Times Square`，两份都要留着。

/// 缓存上限：一个地点一条。各家免费额度按天/按月重置，多留一些不心疼，
/// 但也不能让配置无限变大。所有服务商共用这个上限。
const int addressCacheLimit = 800;

/// 已经查到的地址，键是 [addressCacheKey]（服务商 + 语言 + 坐标）。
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
