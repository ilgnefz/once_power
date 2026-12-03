import 'package:easy_localization/easy_localization.dart';
import 'package:once_power/constant/icon.dart';
import 'package:once_power/constant/l10n.dart';

/// 影视文件的分组类别。
enum TVKind {
  /// 剧集：`S01E02` 这种。
  series,

  /// 番剧：`[字幕组] 番名 [01]` 这种。
  anime,

  /// 电影：`片名.2024.1080p` 这种。
  movie,

  /// 认不出来的，全归到这一组。
  other,
}

extension TVKindLabel on TVKind {
  String get label => switch (this) {
    TVKind.series => tr(AppL10n.tvKindSeries),
    TVKind.anime => tr(AppL10n.tvKindAnime),
    TVKind.movie => tr(AppL10n.tvKindMovie),
    TVKind.other => tr(AppL10n.tvKindOther),
  };
}

extension TVKindIcon on TVKind {
  /// 分组图标：一眼分出这是剧、番、电影还是没认出来的。
  String get icon => switch (this) {
    TVKind.series => AppIcons.tv,
    TVKind.anime => AppIcons.tv,
    TVKind.movie => AppIcons.movie,
    TVKind.other => AppIcons.videoFile,
  };
}

/// 去 TMDB 查资料时走哪个接口。
///
/// 只分两条路：剧集 / 番剧查 `/search/tv` + `/tv/{id}/season/{n}`，电影查
/// `/search/movie`。所以不需要给 [TVKind] 再加一套枚举 —— 直接映射过去即可，
/// `other` 连片名都没认出来，投 null 表示不查。
enum TmdbMedia { tv, movie }

extension TVKindTmdb on TVKind {
  /// 这一类该查哪个接口；`other` 为 null（不进查询队列）。
  TmdbMedia? get tmdbMedia => switch (this) {
    TVKind.series || TVKind.anime => TmdbMedia.tv,
    TVKind.movie => TmdbMedia.movie,
    TVKind.other => null,
  };
}
