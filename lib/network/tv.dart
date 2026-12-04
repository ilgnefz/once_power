import 'package:once_power/enmu/tv.dart';
import 'package:once_power/enmu/tv_info.dart';
import 'package:once_power/model/tv.dart';
import 'package:once_power/model/tv_info.dart';
import 'package:once_power/network/tv_omdb.dart';
import 'package:once_power/network/tv_tmdb.dart';

/// 一次查询的结果：要么是一组候选，要么一条能看懂的错误。
class TVInfoSearch {
  const TVInfoSearch.ok(this.items, {this.fallback}) : error = null;
  const TVInfoSearch.fail(this.error)
    : items = const <TVInfo>[],
      fallback = null;

  final List<TVInfo> items;

  /// 失败原因（`NO_KEY` / `TIMEOUT` / 来源返回的那句话）。
  final String? error;

  /// 电影原名搜不到、拆掉尾部数字重试时的说明。
  /// `original` 是用户填的名字，`title` 是实际搜索词，`part` 是拆出的部数。
  final ({String original, String title, int part})? fallback;

  bool get isOk => error == null;
}

/// 详情查询的结果：要么有完整资料，要么有一条错误。
class TVInfoDetailSearch {
  const TVInfoDetailSearch.ok(this.detail) : error = null;
  const TVInfoDetailSearch.fail(this.error) : detail = null;

  final TVInfoDetail? detail;
  final String? error;

  bool get isOk => error == null;
}

/// 一次查询最多留几条候选：侧边栏一行一条，再多也翻不动。
const int tvInfoLimit = 8;

const Duration tvInfoTimeout = Duration(seconds: 10);

/// 一家影视资料来源的实现。怎么发请求、怎么解析响应，都封在各自后端里；
/// 上层的降级编排、缓存、界面只认这个接口，加来源不用改它们。
abstract interface class TVInfoBackend {
  /// 这一家是否支持语言选择；不支持（OMDb）时设置页隐藏语言框、缓存键不带语言。
  bool get supportsLanguage;

  /// 按片名搜候选。
  Future<TVInfoSearch> search({
    required TVKind kind,
    required String title,
    int? year,
    required String key,
    required String language,
  });

  /// 按选中的候选补详情（剧集含每集标题 / 日期，电影是简介 / 年份）。
  Future<TVInfoDetailSearch> detail({
    required TVInfo candidate,
    required TVKind kind,
    required int season,
    required String key,
    required String language,
  });
}

/// 来源 → 实现。加新来源时在这里加一行。
TVInfoBackend backendOf(TVInfoSource source) => switch (source) {
  TVInfoSource.tmdb => const TmdbBackend(),
  TVInfoSource.omdb => const OmdbBackend(),
};

/// 按分组去查影视资料。
///
/// 只查认得出片名的分组（「其他视频」直接给空结果）。[key] / [source] /
/// [language] 不传就用设置里存的那一份 —— **语言每次请求都要带上**，不支持
/// 语言的来源会忽略它。
///
/// [title] 是用户自己填的搜索词（侧边栏分组上的搜索按钮）：不传就用分组解析
/// 出来的片名。其余行为完全一样，电影该降级还是降级，只是拿这个词去降级。
///
/// 电影多一层降级：片名带「第几部」（`哈利波特3`）时来源的别名表不一定收这
/// 个写法，直接搜会落空。原名没结果就拆掉尾号，用干净片名 + 年份再搜一次，
/// 并把降级说明交给调用方，让用户从候选里挑出想要的那部。剧集不降级：它的
/// 季靠 `剧名 S3` 规则给定，不是从标题尾号猜的。
Future<TVInfoSearch> searchTVInfo(
  TVGroup group, {
  TVInfoSource? source,
  String? key,
  String? language,
  String? title,
}) async {
  if (group.kind == TVKind.other) return const TVInfoSearch.ok(<TVInfo>[]);

  final TVInfoSource target = source ?? currentTVInfoSource();
  final String? apiKey = key ?? tvInfoKey(target);
  if (apiKey == null) return const TVInfoSearch.fail('NO_KEY');

  final String lang = language ?? currentTVInfoLanguage();
  final TVInfoBackend backend = backendOf(target);
  final String query = _searchQuery(title, group.title);
  if (query.isEmpty) return const TVInfoSearch.ok(<TVInfo>[]);

  final TVInfoSearch first = await backend.search(
    kind: group.kind,
    title: query,
    year: group.year,
    key: apiKey,
    language: lang,
  );
  if (group.kind != TVKind.movie || !first.isOk || first.items.isNotEmpty) {
    return first;
  }

  final ({String title, int? part}) split = splitMoviePart(query);
  if (split.part == null || split.title == query) return first;

  final TVInfoSearch retry = await backend.search(
    kind: group.kind,
    title: split.title,
    year: group.year,
    key: apiKey,
    language: lang,
  );
  if (!retry.isOk) return retry;
  return TVInfoSearch.ok(
    retry.items,
    fallback: (original: query, title: split.title, part: split.part!),
  );
}

/// 实际拿去搜的词：用户填了就用用户的，否则用分组解析出来的片名。
String _searchQuery(String? custom, String fallback) {
  final String value = (custom ?? '').trim();
  return value.isEmpty ? fallback.trim() : value;
}

/// 按选中的候选补详情。电影 / 剧集、语言、Key 都交给对应的后端处理。
Future<TVInfoDetailSearch> fetchTVInfoDetail(
  TVInfo candidate, {
  required TVKind kind,
  required int season,
  TVInfoSource? source,
  String? key,
  String? language,
}) async {
  final TVInfoSource target = source ?? currentTVInfoSource();
  final String? apiKey = key ?? tvInfoKey(target);
  final String lang = language ?? currentTVInfoLanguage();
  return backendOf(target).detail(
    candidate: candidate,
    kind: kind,
    season: season,
    key: apiKey ?? '',
    language: lang,
  );
}

/// 从片名尾部拆出「第几部」的数字线索：`哈利波特3` -> (`哈利波特`, 3)，
/// `指环王 III` -> (`指环王`, 3)。这个数字只用来重搜，不当季数存。
///
/// 只认 1-20 的尾号，且前面必须是空白 / 分隔符 / 中日韩文字——避免把
/// `Titanic` 的 `c` 误当罗马数字、把 `007` 的 `07` 误当第 7 部。
({String title, int? part}) splitMoviePart(String value) {
  final String title = value.trim();
  final RegExpMatch? arabic = RegExp(r'(\d{1,2})\s*$').firstMatch(title);
  if (arabic != null && _isPartBoundary(title, arabic.start)) {
    final String base = title.substring(0, arabic.start).trim();
    final int? part = int.tryParse(arabic.group(1)!);
    if (base.isNotEmpty && part != null && part >= 1 && part <= 20) {
      return (title: base, part: part);
    }
  }
  final RegExpMatch? roman = RegExp(
    r'([IVXLCDM]{1,4})\s*$',
    caseSensitive: false,
  ).firstMatch(title);
  if (roman != null && _isPartBoundary(title, roman.start)) {
    final String base = title.substring(0, roman.start).trim();
    final int? part = _romanToInt(roman.group(1)!);
    if (base.isNotEmpty && part != null && part >= 1 && part <= 20) {
      return (title: base, part: part);
    }
  }
  return (title: title, part: null);
}

/// 尾号前是不是一段边界：中文 / 日文 / 韩文 / 空白 / 常见分隔符。
bool _isPartBoundary(String value, int index) =>
    index == 0 ||
    RegExp(r'[\s._\-\u4e00-\u9fff\u3040-\u30ff\uac00-\ud7af]')
        .hasMatch(value[index - 1]);

int? _romanToInt(String value) {
  const Map<String, int> values = <String, int>{
    'I': 1,
    'V': 5,
    'X': 10,
    'L': 50,
    'C': 100,
    'D': 500,
    'M': 1000,
  };
  final List<String> chars = value.toUpperCase().split('');
  int total = 0;
  for (int i = 0; i < chars.length; i++) {
    final int? current = values[chars[i]];
    if (current == null) return null;
    final int? next = i + 1 < chars.length ? values[chars[i + 1]] : null;
    total += (next != null && next > current) ? -current : current;
  }
  return total;
}
