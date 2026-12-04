import 'dart:convert';
import 'dart:io';

import 'package:once_power/constant/text.dart';
import 'package:once_power/enmu/tv.dart';
import 'package:once_power/model/tv_info.dart';
import 'package:once_power/network/client.dart';
import 'package:once_power/network/tv.dart';

/// OMDb：用 `s=` 按片名搜，用 `i=`（IMDb id）查详情；剧集加 `Season=` 拿整季
/// 集列表。Key 走 `apikey` 查询参数，免费额度 1000 次/天。
///
/// 和 TMDB 的差别：id 是 `tt...` 字符串；只有英文，没有语言参数；搜索结果只
/// 有片名 / 年份 / 海报，没有简介和评分，简介要等选中后再查一次详情。
class OmdbBackend implements TVInfoBackend {
  const OmdbBackend();

  @override
  bool get supportsLanguage => false;

  @override
  Future<TVInfoSearch> search({
    required TVKind kind,
    required String title,
    int? year,
    required String key,
    required String language,
  }) async {
    final Map<String, String> query = <String, String>{
      'apikey': key,
      's': title,
      // 番剧在 OMDb 里也算 series，没有单独的动画类型。
      'type': kind == TVKind.movie ? 'movie' : 'series',
    };
    if (year != null && year > 0) query['y'] = '$year';

    final ({String? body, String? error}) result = await _get(
      Uri.https(AppText.omdbHost, '/', query),
    );
    if (result.error != null) return TVInfoSearch.fail(result.error!);

    final Object? decoded = jsonDecode(result.body!);
    if (decoded is! Map<String, dynamic>) {
      return const TVInfoSearch.fail('BAD_RESPONSE');
    }
    if (decoded['Response'] != 'True') {
      final String error = (decoded['Error'] ?? '').toString();
      final String lower = error.toLowerCase();
      // 「没这款片」「搜索词太宽」对上层都算没有候选：让电影降级或用户改词。
      if (lower.contains('not found') || lower.contains('too many results')) {
        return const TVInfoSearch.ok(<TVInfo>[]);
      }
      return TVInfoSearch.fail(error.isEmpty ? 'UNKNOWN' : error);
    }
    return TVInfoSearch.ok(parseOmdbSearch(decoded));
  }

  @override
  Future<TVInfoDetailSearch> detail({
    required TVInfo candidate,
    required TVKind kind,
    required int season,
    required String key,
    required String language,
  }) async {
    if (key.isEmpty) return const TVInfoDetailSearch.fail('NO_KEY');
    final Map<String, String> query = <String, String>{
      'apikey': key,
      'i': candidate.id,
      'plot': 'short',
    };
    // 电影没有季；剧集按当前分组的季号拿整季。
    if (kind != TVKind.movie) query['Season'] = '${season > 0 ? season : 1}';

    final ({String? body, String? error}) result = await _get(
      Uri.https(AppText.omdbHost, '/', query),
    );
    if (result.error != null) return TVInfoDetailSearch.fail(result.error!);

    final Object? decoded = jsonDecode(result.body!);
    if (decoded is! Map<String, dynamic>) {
      return const TVInfoDetailSearch.fail('BAD_RESPONSE');
    }
    if (decoded['Response'] != 'True') {
      final String error = (decoded['Error'] ?? '').toString();
      return TVInfoDetailSearch.fail(error.isEmpty ? 'UNKNOWN' : error);
    }
    return TVInfoDetailSearch.ok(
      kind == TVKind.movie
          ? _movieDetail(decoded, candidate, kind, season)
          : _seriesDetail(decoded, candidate, kind, season),
    );
  }
}

/// OMDb 搜索的 `Search` 数组 → 候选列表。
List<TVInfo> parseOmdbSearch(Map<String, dynamic> json) {
  final Object? raw = json['Search'];
  if (raw is! List) return const <TVInfo>[];
  final List<TVInfo> items = <TVInfo>[];
  for (final Object? item in raw) {
    if (item is! Map<String, dynamic>) continue;
    final String id = (item['imdbID'] ?? '').toString().trim();
    final String title = (item['Title'] ?? '').toString().trim();
    if (id.isEmpty || title.isEmpty) continue;
    items.add(
      TVInfo(
        id: id,
        title: title,
        year: _yearOf(item['Year']),
        poster: _posterOf(item['Poster']),
      ),
    );
    if (items.length >= tvInfoLimit) break;
  }
  return items;
}

/// OMDb 季详情的 `Episodes` 数组 → 每集信息。
List<TVEpisodeInfo> parseOmdbEpisodes(Map<String, dynamic> json) {
  final Object? raw = json['Episodes'];
  if (raw is! List) return const <TVEpisodeInfo>[];
  final List<TVEpisodeInfo> episodes = <TVEpisodeInfo>[];
  for (final Object? item in raw) {
    if (item is! Map<String, dynamic>) continue;
    final int? number = int.tryParse((item['Episode'] ?? '').toString());
    if (number == null) continue;
    final String title = (item['Title'] ?? '').toString().trim();
    final String released = (item['Released'] ?? '').toString().trim();
    episodes.add(
      TVEpisodeInfo(
        number: number,
        title: title.isEmpty ? 'Episode $number' : title,
        airDate: released.isEmpty || released == 'N/A' ? null : released,
      ),
    );
  }
  return episodes;
}

TVInfoDetail _movieDetail(
  Map<String, dynamic> json,
  TVInfo candidate,
  TVKind kind,
  int season,
) {
  final String title = (json['Title'] ?? '').toString().trim();
  final String plot = (json['Plot'] ?? '').toString().trim();
  return TVInfoDetail(
    id: candidate.id,
    title: title.isEmpty ? candidate.title : title,
    type: kind,
    season: season,
    year: _yearOf(json['Year']) ?? candidate.year,
    overview: plot.isEmpty || plot == 'N/A' ? candidate.overview : plot,
    score: candidate.score,
    poster: _posterOf(json['Poster']) ?? candidate.poster,
  );
}

TVInfoDetail _seriesDetail(
  Map<String, dynamic> json,
  TVInfo candidate,
  TVKind kind,
  int season,
) {
  final String title = (json['Title'] ?? '').toString().trim();
  return TVInfoDetail(
    id: candidate.id,
    title: title.isEmpty ? candidate.title : title,
    type: kind,
    season: season,
    year: candidate.year,
    overview: candidate.overview,
    score: candidate.score,
    poster: _posterOf(json['Poster']) ?? candidate.poster,
    episodes: parseOmdbEpisodes(json),
  );
}

/// 一次 GET；把 HTTP 错误和网络异常统一成 `error`，正常响应给 `body`。
///
/// OMDb 的 Key 在 URL 的 `apikey` 上，没有 Bearer，所以不需要额外请求头。
Future<({String? body, String? error})> _get(Uri uri) async {
  final NetResponse response = await getText(
    uri,
    receiveTimeout: tvInfoTimeout,
  );
  if (response.error != null) return (body: null, error: response.error);
  if (response.status != HttpStatus.ok) {
    return (body: null, error: 'HTTP ${response.status}');
  }
  return (body: response.body, error: null);
}

/// OMDb 的年份可能是 `2008–2013`（en dash），取第一段。
int? _yearOf(Object? value) {
  final String text = value?.toString() ?? '';
  final String first = text.split(RegExp(r'[–-]')).first.trim();
  final int? year = int.tryParse(first);
  return year == null || year <= 0 ? null : year;
}

String? _posterOf(Object? value) {
  final String url = value?.toString().trim() ?? '';
  return url.isEmpty || url == 'N/A' ? null : url;
}
