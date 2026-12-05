import 'dart:async';

import 'package:once_power/constant/key.dart';
import 'package:once_power/enmu/tv.dart';
import 'package:once_power/service/storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'tv_rule.g.dart';

/// 剧集 / 番剧的命名模板。空串 = 用默认写法（见 `defaultTVTemplate`）。
///
/// 存在设置里而不是 `TVLayout` 里：模板是用户对「以后所有影视文件」的偏好，
/// 换一批视频、重启软件都该还在；`TVLayout` 那些拖拽 / 改名只属于当前这批文件。
@riverpod
class TvNameTemplate extends _$TvNameTemplate {
  @override
  String build() => StorageService.getString(AppKeys.tvNameTemplate) ?? '';

  void update(String value) {
    if (state == value) return;
    state = value;
    unawaited(StorageService.setString(AppKeys.tvNameTemplate, value));
  }
}

/// 电影的命名模板，语义同 [TvNameTemplate]。
@riverpod
class MovieNameTemplate extends _$MovieNameTemplate {
  @override
  String build() => StorageService.getString(AppKeys.movieNameTemplate) ?? '';

  void update(String value) {
    if (state == value) return;
    state = value;
    unawaited(StorageService.setString(AppKeys.movieNameTemplate, value));
  }
}

/// 季在文件名里的写法（`1` / `S01` / `第一季` / `I`）。
///
/// 和模板一样放在设置里：它是对「以后所有影视文件」的偏好，不属于当前这批。
/// 默认裸数字 —— 改版前季变量输出的就是 `1`，不改设置等于维持原样。
/// 比集多一档罗马数字，所以用 [TVSeasonFormat]。
@riverpod
class SeasonFormat extends _$SeasonFormat {
  @override
  TVSeasonFormat build() =>
      StorageService.getEnum(AppKeys.seasonFormat, TVSeasonFormat.values);

  void update(TVSeasonFormat value) {
    if (state == value) return;
    state = value;
    unawaited(
      StorageService.setEnum(
        AppKeys.seasonFormat,
        TVSeasonFormat.values,
        value,
      ),
    );
  }
}

/// 集在文件名里的写法，语义同 [SeasonFormat]；没有罗马数字那一档。
@riverpod
class EpisodeFormat extends _$EpisodeFormat {
  @override
  TVNumberFormat build() =>
      StorageService.getEnum(AppKeys.episodeFormat, TVNumberFormat.values);

  void update(TVNumberFormat value) {
    if (state == value) return;
    state = value;
    unawaited(
      StorageService.setEnum(
        AppKeys.episodeFormat,
        TVNumberFormat.values,
        value,
      ),
    );
  }
}
