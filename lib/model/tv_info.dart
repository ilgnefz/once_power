import 'package:flutter/foundation.dart';
import 'package:once_power/enmu/tv.dart';

/// 从影视资料来源（目前是 TMDB）查到的一条候选：一部剧 / 一部电影。
///
/// 只留列表里要显示、以后改名字要用到的字段：片名、原名、年份、简介、评分、
/// 海报。季集列表要等用户选定之后再按 [id] 单独查，搜索接口不带。
@immutable
class const TVInfo({
  /// 来源那边的 id：TMDB 是数字、OMDb 是 `tt...`，统一按字符串存，以后拿它
  /// 查详情 / 季集。
  required final String id,

  /// 翻译后的片名（跟着设置里的语言偏好走）。
  required final String title,

  /// 原始片名，语言偏好不是原文时才有参考价值。
  final String? originalTitle,

  /// 首播 / 上映年份；拿不到就是 null。
  final int? year,

  /// 简介；有的条目是空串。
  final String? overview,

  /// 评分，0-10。
  final double score = 0,

  /// 海报的完整地址；没图时 null。
  final String? poster,
}) {
  /// 列表里显示的一行：片名 + 年份。
  String get label => year == null ? title : '$title ($year)';

  /// 同一个来源里 id 就是身份：换语言重新查，同一条仍然算同一条。
  @override
  bool operator ==(Object other) => other is TVInfo && other.id == id;

  @override
  int get hashCode => id.hashCode;

  /// 本地缓存用：字段都是 JSON 能直接装的基本类型。
  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'title': title,
    'originalTitle': originalTitle,
    'year': year,
    'overview': overview,
    'score': score,
    'poster': poster,
  };

  factory TVInfo.fromJson(Map<String, dynamic> json) => TVInfo(
    // 旧缓存里 TMDB 的 id 是数字，统一转字符串；OMDb 本来就是 `tt...`。
    id: (json['id'] ?? '').toString(),
    title: (json['title'] as String?) ?? '',
    originalTitle: json['originalTitle'] as String?,
    year: (json['year'] as num?)?.toInt(),
    overview: json['overview'] as String?,
    score: (json['score'] as num?)?.toDouble() ?? 0,
    poster: json['poster'] as String?,
  );
}

/// 一条剧集 / 电影的完整资料，本地缓存的就是这份。
///
/// 搜索接口只给片名、年份这些；每集的标题和播出日期要按选中的 id 再查一次
/// `/tv/{id}/season/{n}`。类型 / 季数来自文件分组，年份来自搜索候选。
@immutable
class const TVInfoDetail({
  required final String id,
  required final String title,
  required final TVKind type,
  final int season = 0,
  final int? year,
  final String? originalTitle,
  final String? overview,
  final double score = 0,
  final String? poster,
  final List<TVEpisodeInfo> episodes = const <TVEpisodeInfo>[],
}) {
  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'title': title,
    'type': type.name,
    'season': season,
    'year': year,
    'originalTitle': originalTitle,
    'overview': overview,
    'score': score,
    'poster': poster,
    'episodes': episodes.map((TVEpisodeInfo e) => e.toJson()).toList(),
  };

  factory TVInfoDetail.fromJson(Map<String, dynamic> json) => TVInfoDetail(
    id: (json['id'] ?? '').toString(),
    title: (json['title'] as String?) ?? '',
    type: TVKind.values.asNameMap()[json['type']] ?? TVKind.other,
    season: (json['season'] as num?)?.toInt() ?? 0,
    year: (json['year'] as num?)?.toInt(),
    originalTitle: json['originalTitle'] as String?,
    overview: json['overview'] as String?,
    score: (json['score'] as num?)?.toDouble() ?? 0,
    poster: json['poster'] as String?,
    episodes: <TVEpisodeInfo>[
      for (final Object? item
          in json['episodes'] as List<Object?>? ?? const <Object?>[])
        if (item is Map<String, dynamic>) TVEpisodeInfo.fromJson(item),
    ],
  );
}

/// 一集的信息：[number] 是集数，[title] 是每集标题，[airDate] 是播出日期。
@immutable
class const TVEpisodeInfo({
  required final int number,
  required final String title,
  final String? airDate,
}) {
  Map<String, dynamic> toJson() => <String, dynamic>{
    'number': number,
    'title': title,
    'airDate': airDate,
  };

  factory TVEpisodeInfo.fromJson(Map<String, dynamic> json) => TVEpisodeInfo(
    number: (json['number'] as num?)?.toInt() ?? 0,
    title: (json['title'] as String?) ?? '',
    airDate: json['airDate'] as String?,
  );
}
