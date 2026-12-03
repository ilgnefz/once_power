import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:once_power/constant/text.dart';
import 'package:once_power/enmu/tv.dart';
import 'package:once_power/enmu/tv_info.dart';
import 'package:once_power/model/tv.dart';
import 'package:once_power/model/tv_info.dart';

/// 一次查询的结果：要么是一组候选，要么一条能看懂的错误。
class TVInfoSearch {
  const TVInfoSearch.ok(this.items) : error = null;
  const TVInfoSearch.fail(this.error) : items = const <TVInfo>[];

  final List<TVInfo> items;

  /// 失败原因（`NO_KEY` / `TIMEOUT` / 来源返回的那句话）。
  final String? error;

  bool get isOk => error == null;
}

/// 一次查询最多留几条候选：侧边栏一行一条，再多也翻不动。
const int tvInfoLimit = 8;

const Duration tvInfoTimeout = Duration(seconds: 10);

/// 按分组去查影视资料。
///
/// 只查认得出片名的分组（「其他视频」的 [TVKind.tmdbMedia] 是 null，直接给
/// 空结果）。[key] / [source] / [language] 不传就用设置里存的那一份 ——
/// **语言每次请求都要带上**，TMDB 不传就按英文返回。
Future<TVInfoSearch> searchTVInfo(
  TVGroup group, {
  TVInfoSource? source,
  String? key,
  TVInfoLanguage? language,
}) async {
  final TmdbMedia? media = group.kind.tmdbMedia;
  if (media == null) return const TVInfoSearch.ok(<TVInfo>[]);

  final TVInfoSource target = source ?? currentTVInfoSource();
  final String? apiKey = key ?? tvInfoKey(target);
  if (apiKey == null) return const TVInfoSearch.fail('NO_KEY');

  final TVInfoLanguage lang = language ?? currentTVInfoLanguage();
  final Uri uri = _searchUrl(media, group, apiKey, lang.code);

  final Dio dio = _dio(apiKey);
  try {
    final Response<dynamic> response = await dio.getUri<dynamic>(uri);
    final String body = response.data?.toString() ?? '';
    if (response.statusCode != HttpStatus.ok) {
      final String reason = _error(body);
      return TVInfoSearch.fail(
        reason.isEmpty ? 'HTTP ${response.statusCode}' : reason,
      );
    }
    return TVInfoSearch.ok(_parse(body));
  } on DioException catch (error) {
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.error is TimeoutException) {
      return const TVInfoSearch.fail('TIMEOUT');
    }
    return TVInfoSearch.fail(error.message ?? '$error');
  } on TimeoutException {
    return const TVInfoSearch.fail('TIMEOUT');
  } catch (error) {
    return TVInfoSearch.fail('$error');
  } finally {
    dio.close();
  }
}

/// 搜索和详情共用的 dio 配置。Key 走 Authorization 头，语言在各自的 URL 上。
Dio _dio(String apiKey) => Dio(
  BaseOptions(
    connectTimeout: const Duration(seconds: 5),
    receiveTimeout: tvInfoTimeout,
    headers: <String, dynamic>{
      HttpHeaders.acceptHeader: 'application/json',
      HttpHeaders.authorizationHeader: 'Bearer $apiKey',
    },
    // 自己按状态码取正文里的错误说明，不让 dio 提前把非 2xx 抛成异常。
    validateStatus: (int? status) => status != null,
    // 拿原始字符串，沿用 jsonDecode，免得不同 content-type 给出两种 data。
    responseType: ResponseType.plain,
  ),
);

/// 详情查询的结果：要么有完整资料，要么有一条错误。
class TVInfoDetailSearch {
  const TVInfoDetailSearch.ok(this.detail) : error = null;
  const TVInfoDetailSearch.fail(this.error) : detail = null;

  final TVInfoDetail? detail;
  final String? error;

  bool get isOk => error == null;
}

/// 按选中的候选补一季的详情：标题 / 类型 / 季数 / 集数 / 每集标题和日期 / 年份。
///
/// 电影没有季和集，搜索候选本身就是完整资料，不发额外请求。
Future<TVInfoDetailSearch> fetchTVInfoDetail(
  TVInfo candidate, {
  required TmdbMedia media,
  required TVKind type,
  required int season,
  TVInfoSource? source,
  String? key,
  TVInfoLanguage? language,
}) async {
  final TVInfoSource target = source ?? currentTVInfoSource();
  final String? apiKey = key ?? tvInfoKey(target);
  final TVInfoLanguage lang = language ?? currentTVInfoLanguage();
  List<TVEpisodeInfo> episodes = const <TVEpisodeInfo>[];

  if (media == TmdbMedia.tv) {
    if (apiKey == null) return const TVInfoDetailSearch.fail('NO_KEY');
    final int seasonNumber = season > 0 ? season : 1;
    final Uri uri = Uri.https(
      AppText.tmdbHost,
      '${AppText.tmdbTvPath}/${candidate.id}/season/$seasonNumber',
      <String, String>{'language': lang.code},
    );
    final Dio dio = _dio(apiKey);
    try {
      final Response<dynamic> response = await dio.getUri<dynamic>(uri);
      final String body = response.data?.toString() ?? '';
      if (response.statusCode != HttpStatus.ok) {
        final String reason = _error(body);
        return TVInfoDetailSearch.fail(
          reason.isEmpty ? 'HTTP ${response.statusCode}' : reason,
        );
      }
      episodes = _parseEpisodes(body);
    } on DioException catch (error) {
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.sendTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.error is TimeoutException) {
        return const TVInfoDetailSearch.fail('TIMEOUT');
      }
      return TVInfoDetailSearch.fail(error.message ?? '$error');
    } on TimeoutException {
      return const TVInfoDetailSearch.fail('TIMEOUT');
    } catch (error) {
      return TVInfoDetailSearch.fail('$error');
    } finally {
      dio.close();
    }
  }

  return TVInfoDetailSearch.ok(
    TVInfoDetail(
      id: candidate.id,
      title: candidate.title,
      type: type,
      season: season,
      year: candidate.year,
      originalTitle: candidate.originalTitle,
      overview: candidate.overview,
      score: candidate.score,
      poster: candidate.poster,
      episodes: episodes,
    ),
  );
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

Uri _searchUrl(TmdbMedia media, TVGroup group, String apiKey, String language) {
  final Map<String, String> query = <String, String>{
    'query': group.title,
    'language': language,
    'include_adult': 'true',
  };
  switch (media) {
    case TmdbMedia.tv:
      return Uri.https(AppText.tmdbHost, AppText.tmdbSearchTvPath, query);
    case TmdbMedia.movie:
      // 电影带上年份：同名翻拍片靠它把对的那部排前面。
      if (group.year != null) query['year'] = '${group.year}';
      return Uri.https(AppText.tmdbHost, AppText.tmdbSearchMoviePath, query);
  }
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
    final Object? id = raw['id'];
    final String title = (raw['name'] ?? raw['title'] ?? '').toString().trim();
    if (id is! int || title.isEmpty) continue;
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
