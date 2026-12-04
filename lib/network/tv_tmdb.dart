import 'dart:convert';
import 'dart:io';

import 'package:once_power/constant/text.dart';
import 'package:once_power/enmu/tv.dart';
import 'package:once_power/model/tv_info.dart';
import 'package:once_power/network/client.dart';
import 'package:once_power/network/tv.dart';

/// TMDB：按片名搜剧集 / 电影，剧集再按季补每集标题和播出日期。
///
/// 语言走 `language` 查询参数（不传就按英文返回）；Key 走 Authorization
/// 的 Bearer 头（v4 读写令牌）。
class TmdbBackend implements TVInfoBackend {
  const TmdbBackend();

  @override
  bool get supportsLanguage => true;

  @override
  Future<TVInfoSearch> search({
    required TVKind kind,
    required String title,
    int? year,
    required String key,
    required String language,
  }) async {
    final TmdbMedia? media = kind.tmdbMedia;
    if (media == null) return const TVInfoSearch.ok(<TVInfo>[]);
    return _searchOnce(media, title, year, key, language);
  }

  @override
  Future<TVInfoDetailSearch> detail({
    required TVInfo candidate,
    required TVKind kind,
    required int season,
    required String key,
    required String language,
  }) async {
    final TmdbMedia? media = kind.tmdbMedia;
    if (media == null) return const TVInfoDetailSearch.fail('NO_MEDIA');

    List<TVEpisodeInfo> episodes = const <TVEpisodeInfo>[];
    // 实际取到集名的那一季：`season` 是分组从文件名猜出来的（手动搜索换剧
    // 之后经常对不上），真正有集名的是下面请求成功的那一季，改名时的
    // `Sxx` 要按它写，而不是照抄分组季号。
    int actualSeason = season;
    if (media == TmdbMedia.tv) {
      if (key.isEmpty) return const TVInfoDetailSearch.fail('NO_KEY');
      final int wanted = season > 0 ? season : 1;
      _SeasonEpisodes result = await _season(
        candidate.id,
        wanted,
        key,
        language,
      );
      // 只有「这一季不存在」才退到第 1 季：手动搜索换了一部剧时，分组季号
      // 常常是旧剧的（比如第 3 季），新剧只有一季就会 404。网络错误 / 限流
      // 不能退，否则会把第 1 季的集名安到第 3 季的文件上。
      if (result.notFound && wanted != 1) {
        result = await _season(candidate.id, 1, key, language);
      }
      if (result.error != null) return TVInfoDetailSearch.fail(result.error!);
      episodes = result.episodes;
      actualSeason = result.season;
    }

    return TVInfoDetailSearch.ok(
      TVInfoDetail(
        id: candidate.id,
        title: candidate.title,
        type: kind,
        season: actualSeason,
        year: candidate.year,
        originalTitle: candidate.originalTitle,
        overview: candidate.overview,
        score: candidate.score,
        poster: candidate.poster,
        episodes: episodes,
      ),
    );
  }
}

/// 发一次搜索请求；错误 / 超时语义跟拆分前完全一致。
Future<TVInfoSearch> _searchOnce(
  TmdbMedia media,
  String title,
  int? year,
  String apiKey,
  String language,
) async {
  final Map<String, String> query = <String, String>{
    'query': title,
    'language': language,
    'include_adult': 'true',
  };
  if (media == TmdbMedia.movie && year != null) query['year'] = '$year';
  final Uri uri = Uri.https(
    AppText.tmdbHost,
    media == TmdbMedia.tv
        ? AppText.tmdbSearchTvPath
        : AppText.tmdbSearchMoviePath,
    query,
  );

  final NetResponse response = await getText(
    uri,
    headers: _authHeader(apiKey),
    receiveTimeout: tvInfoTimeout,
  );
  if (response.error != null) return TVInfoSearch.fail(response.error!);
  if (response.status != HttpStatus.ok) {
    final String reason = _error(response.body);
    return TVInfoSearch.fail(
      reason.isEmpty ? 'HTTP ${response.status}' : reason,
    );
  }
  return TVInfoSearch.ok(_parse(response.body));
}

/// TMDB v4 的读写令牌走 Bearer 头，不放在 URL 上。
Map<String, dynamic> _authHeader(String apiKey) => <String, dynamic>{
  HttpHeaders.authorizationHeader: 'Bearer $apiKey',
};

/// 拉一季的集名。`notFound` 单独标出来：这一季不存在时可以退到第 1 季，
/// 别的失败（网络 / 鉴权 / 限流）不能用第 1 季顶替。
class _SeasonEpisodes {
  const _SeasonEpisodes.ok(this.season, this.episodes)
    : error = null,
      notFound = false;
  const _SeasonEpisodes.fail(this.error, {this.notFound = false})
    : season = 0,
      episodes = const <TVEpisodeInfo>[];

  final int season;
  final List<TVEpisodeInfo> episodes;
  final String? error;
  final bool notFound;
}

Future<_SeasonEpisodes> _season(
  String id,
  int season,
  String key,
  String language,
) async {
  final Uri uri = Uri.https(
    AppText.tmdbHost,
    '${AppText.tmdbTvPath}/$id/season/$season',
    <String, String>{'language': language},
  );
  final NetResponse response = await getText(
    uri,
    headers: _authHeader(key),
    receiveTimeout: tvInfoTimeout,
  );
  if (response.error != null) return _SeasonEpisodes.fail(response.error!);
  if (response.status == HttpStatus.notFound) {
    return const _SeasonEpisodes.fail('HTTP 404', notFound: true);
  }
  if (response.status != HttpStatus.ok) {
    final String reason = _error(response.body);
    return _SeasonEpisodes.fail(
      reason.isEmpty ? 'HTTP ${response.status}' : reason,
    );
  }
  return _SeasonEpisodes.ok(season, _parseEpisodes(response.body));
}

/// 季详情里的 episodes：集数、每集标题、播出日期。
List<TVEpisodeInfo> _parseEpisodes(String body) {
  final Object? decoded = jsonDecode(body);
  if (decoded is! Map<String, dynamic>) return const <TVEpisodeInfo>[];
  final List<Object?> raw =
      decoded['episodes'] as List<Object?>? ?? const <Object?>[];
  final List<TVEpisodeInfo> episodes = <TVEpisodeInfo>[];
  for (final Object? item in raw) {
    if (item is! Map<String, dynamic>) continue;
    final Object? number = item['episode_number'];
    if (number is! num) continue;
    final String title = (item['name'] ?? '').toString().trim();
    final String? date = (item['air_date'] as String?)?.trim();
    episodes.add(
      TVEpisodeInfo(
        number: number.toInt(),
        title: title.isEmpty ? 'Episode ${number.toInt()}' : title,
        airDate: date == null || date.isEmpty ? null : date,
      ),
    );
  }
  return episodes;
}

/// 把搜索结果里的几条候选拿出来。字段名剧集和电影不一样（`name` / `title`、
/// `first_air_date` / `release_date`），两种都试。
List<TVInfo> _parse(String body) {
  final Object? decoded = jsonDecode(body);
  if (decoded is! Map<String, dynamic>) return const <TVInfo>[];
  final List<Object?> results =
      decoded['results'] as List<Object?>? ?? const <Object?>[];
  final List<TVInfo> items = <TVInfo>[];
  for (final Object? raw in results) {
    if (raw is! Map<String, dynamic>) continue;
    final String id = (raw['id'] ?? '').toString();
    final String title = (raw['name'] ?? raw['title'] ?? '').toString().trim();
    if (id.isEmpty || title.isEmpty) continue;
    final String date = (raw['first_air_date'] ?? raw['release_date'] ?? '')
        .toString();
    final int year = int.tryParse(date.split('-').first) ?? 0;
    final String? poster = (raw['poster_path'] as String?)?.trim();
    items.add(
      TVInfo(
        id: id,
        title: title,
        originalTitle: (raw['original_name'] ?? raw['original_title'])
            ?.toString()
            .trim(),
        year: year == 0 ? null : year,
        overview: (raw['overview'] as String?)?.trim(),
        score: (raw['vote_average'] as num?)?.toDouble() ?? 0,
        poster: poster == null || poster.isEmpty
            ? null
            : '${AppText.tmdbPosterUrl}$poster',
      ),
    );
    if (items.length >= tvInfoLimit) break;
  }
  return items;
}

/// 来源返回的错误正文里那句话；解不出来就返回空串。
String _error(String body) {
  try {
    final Object? decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) {
      final Object? message = decoded['status_message'] ?? decoded['errors'];
      if (message != null) return message.toString();
    }
  } on FormatException {
    // 不是 JSON（网关的 HTML 错误页之类），交给调用方按状态码报。
  }
  return '';
}
