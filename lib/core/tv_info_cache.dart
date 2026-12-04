import 'dart:convert';

import 'package:once_power/constant/key.dart';
import 'package:once_power/enmu/tv.dart';
import 'package:once_power/enmu/tv_info.dart';
import 'package:once_power/model/tv.dart';
import 'package:once_power/model/tv_info.dart';
import 'package:once_power/service/storage.dart';

/// 影视资料查询结果的本地缓存。
///
/// 点「获取」先查这里，命中就不再发请求。缓存键把「来源 / 语言 / 分组 id」
/// 都拼进去：分组 id 本身是 `类别|片名|季`，所以同剧第 1 季和第 2 季互不
/// 覆盖；换语言重新查也是另一份（候选的片名是跟着语言走的）。
String tvInfoCacheKey(TVGroup group, {TVInfoSource? source, String? language}) {
  final TVInfoSource target = source ?? currentTVInfoSource();
  return '${target.name}:${_langOf(target, language)}:${group.id}';
}

/// 不支持语言的来源（OMDb）固定用一个占位，避免同一条数据按语言存好几份。
String _langOf(TVInfoSource source, String? language) =>
    source.supportsLanguage ? (language ?? currentTVInfoLanguage()) : '-';

/// 有缓存就返回候选列表（可能是空的：查到了但确实没有结果也算命中）。
/// 没缓存或存档坏了返回 null，让调用方去发请求。
List<TVInfo>? readTVInfoCache(
  TVGroup group, {
  TVInfoSource? source,
  String? language,
}) {
  final Object? raw = _readMap(
    AppKeys.tvInfoCache,
  )[tvInfoCacheKey(group, source: source, language: language)];
  if (raw is! List<Object?>) return null;
  final List<TVInfo> items = <TVInfo>[];
  for (final Object? data in raw) {
    if (data is! Map<String, dynamic>) continue;
    final TVInfo item = TVInfo.fromJson(data);
    // 存档被手改坏时别把空片名塞进候选列表。
    if (item.id.isEmpty || item.title.isEmpty) continue;
    items.add(item);
  }
  return items;
}

/// 只有失败的结果不缓存：Key 错了 / 超时了，下次点「获取」还得能重试。
bool hasTVInfoCache(TVGroup group, {TVInfoSource? source, String? language}) =>
    readTVInfoCache(group, source: source, language: language) != null;

Future<void> writeTVInfoCache(
  TVGroup group,
  List<TVInfo> items, {
  TVInfoSource? source,
  String? language,
}) async {
  final Map<String, dynamic> all = _readMap(AppKeys.tvInfoCache);
  all[tvInfoCacheKey(group, source: source, language: language)] = items
      .map((TVInfo item) => item.toJson())
      .toList();
  await StorageService.setString(AppKeys.tvInfoCache, jsonEncode(all));
}

/* ------------------------------ 详情 ------------------------------ */

/// 详情缓存键：来源 / 语言 / 类型 / 来源 id / 季。
///
/// 和分组标题无关：同一部剧被用户改过组名，或同剧不同季，该共用还是分开都
/// 由这几个字段决定；第 1 季和第 2 季的每集标题当然不能混。
String tvInfoDetailCacheKey(
  String id,
  TVKind type,
  int season, {
  TVInfoSource? source,
  String? language,
}) {
  final TVInfoSource target = source ?? currentTVInfoSource();
  return '${target.name}:${_langOf(target, language)}:${type.name}:$id:S$season';
}

/// 读详情缓存；没存过 / 存档坏了返回 null。
TVInfoDetail? readTVInfoDetail(
  String id,
  TVKind type,
  int season, {
  TVInfoSource? source,
  String? language,
}) {
  final Object? raw = _readMap(
    AppKeys.tvInfoDetailCache,
  )[tvInfoDetailCacheKey(id, type, season, source: source, language: language)];
  if (raw is! Map<String, dynamic>) return null;
  final TVInfoDetail detail = TVInfoDetail.fromJson(raw);
  if (detail.title.isEmpty) return null;
  return detail;
}

Future<void> writeTVInfoDetail(
  TVInfoDetail detail, {

  /// 缓存键用的季号，默认取详情自己的。
  ///
  /// 分组季号（请求时用的那个）和详情里记的实际季可能不同：某季不存在时会
  /// 退到第 1 季，详情记 1、键还得按分组的季存，不然 `detailOf` 按分组季读
  /// 就永远读不到。
  int? season,
  TVInfoSource? source,
  String? language,
}) async {
  final Map<String, dynamic> all = _readMap(AppKeys.tvInfoDetailCache);
  all[tvInfoDetailCacheKey(
    detail.id,
    detail.type,
    season ?? detail.season,
    source: source,
    language: language,
  )] = detail
      .toJson();
  await StorageService.setString(AppKeys.tvInfoDetailCache, jsonEncode(all));
}

/// 读整份缓存表。SharedPreferences 里没有 map，统一编码成一个 JSON 对象；
/// 坏数据当空表，比让查询页崩掉好。
Map<String, dynamic> _readMap(String storageKey) {
  final String raw = StorageService.getString(storageKey) ?? '';
  if (raw.isEmpty) return <String, dynamic>{};
  try {
    final Object? decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) return decoded;
  } on FormatException {
    // 落到下面的空表。
  }
  return <String, dynamic>{};
}
