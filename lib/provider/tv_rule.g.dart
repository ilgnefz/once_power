// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tv_rule.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 剧集 / 番剧的命名模板。空串 = 用默认写法（见 `defaultTVTemplate`）。
///
/// 存在设置里而不是 `TVLayout` 里：模板是用户对「以后所有影视文件」的偏好，
/// 换一批视频、重启软件都该还在；`TVLayout` 那些拖拽 / 改名只属于当前这批文件。

@ProviderFor(TvNameTemplate)
final tvNameTemplateProvider = TvNameTemplateProvider._();

/// 剧集 / 番剧的命名模板。空串 = 用默认写法（见 `defaultTVTemplate`）。
///
/// 存在设置里而不是 `TVLayout` 里：模板是用户对「以后所有影视文件」的偏好，
/// 换一批视频、重启软件都该还在；`TVLayout` 那些拖拽 / 改名只属于当前这批文件。
final class TvNameTemplateProvider
    extends $NotifierProvider<TvNameTemplate, String> {
  /// 剧集 / 番剧的命名模板。空串 = 用默认写法（见 `defaultTVTemplate`）。
  ///
  /// 存在设置里而不是 `TVLayout` 里：模板是用户对「以后所有影视文件」的偏好，
  /// 换一批视频、重启软件都该还在；`TVLayout` 那些拖拽 / 改名只属于当前这批文件。
  TvNameTemplateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tvNameTemplateProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tvNameTemplateHash();

  @$internal
  @override
  TvNameTemplate create() => TvNameTemplate();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$tvNameTemplateHash() => r'af395a1ece172ea676400853d72a59e3573a6ffe';

/// 剧集 / 番剧的命名模板。空串 = 用默认写法（见 `defaultTVTemplate`）。
///
/// 存在设置里而不是 `TVLayout` 里：模板是用户对「以后所有影视文件」的偏好，
/// 换一批视频、重启软件都该还在；`TVLayout` 那些拖拽 / 改名只属于当前这批文件。

abstract class _$TvNameTemplate extends $Notifier<String> {
  String build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String, String>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String, String>,
              String,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// 电影的命名模板，语义同 [TvNameTemplate]。

@ProviderFor(MovieNameTemplate)
final movieNameTemplateProvider = MovieNameTemplateProvider._();

/// 电影的命名模板，语义同 [TvNameTemplate]。
final class MovieNameTemplateProvider
    extends $NotifierProvider<MovieNameTemplate, String> {
  /// 电影的命名模板，语义同 [TvNameTemplate]。
  MovieNameTemplateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'movieNameTemplateProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$movieNameTemplateHash();

  @$internal
  @override
  MovieNameTemplate create() => MovieNameTemplate();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$movieNameTemplateHash() => r'818b9a9790b7b49bafb4ec25f601e15453f4e304';

/// 电影的命名模板，语义同 [TvNameTemplate]。

abstract class _$MovieNameTemplate extends $Notifier<String> {
  String build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String, String>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String, String>,
              String,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// 季在文件名里的写法（`1` / `S01` / `第一季` / `I`）。
///
/// 和模板一样放在设置里：它是对「以后所有影视文件」的偏好，不属于当前这批。
/// 默认裸数字 —— 改版前季变量输出的就是 `1`，不改设置等于维持原样。
/// 比集多一档罗马数字，所以用 [TVSeasonFormat]。

@ProviderFor(SeasonFormat)
final seasonFormatProvider = SeasonFormatProvider._();

/// 季在文件名里的写法（`1` / `S01` / `第一季` / `I`）。
///
/// 和模板一样放在设置里：它是对「以后所有影视文件」的偏好，不属于当前这批。
/// 默认裸数字 —— 改版前季变量输出的就是 `1`，不改设置等于维持原样。
/// 比集多一档罗马数字，所以用 [TVSeasonFormat]。
final class SeasonFormatProvider
    extends $NotifierProvider<SeasonFormat, TVSeasonFormat> {
  /// 季在文件名里的写法（`1` / `S01` / `第一季` / `I`）。
  ///
  /// 和模板一样放在设置里：它是对「以后所有影视文件」的偏好，不属于当前这批。
  /// 默认裸数字 —— 改版前季变量输出的就是 `1`，不改设置等于维持原样。
  /// 比集多一档罗马数字，所以用 [TVSeasonFormat]。
  SeasonFormatProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'seasonFormatProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$seasonFormatHash();

  @$internal
  @override
  SeasonFormat create() => SeasonFormat();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TVSeasonFormat value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TVSeasonFormat>(value),
    );
  }
}

String _$seasonFormatHash() => r'660f93365b091e8ada1116179fff2b2baa1872c8';

/// 季在文件名里的写法（`1` / `S01` / `第一季` / `I`）。
///
/// 和模板一样放在设置里：它是对「以后所有影视文件」的偏好，不属于当前这批。
/// 默认裸数字 —— 改版前季变量输出的就是 `1`，不改设置等于维持原样。
/// 比集多一档罗马数字，所以用 [TVSeasonFormat]。

abstract class _$SeasonFormat extends $Notifier<TVSeasonFormat> {
  TVSeasonFormat build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<TVSeasonFormat, TVSeasonFormat>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<TVSeasonFormat, TVSeasonFormat>,
              TVSeasonFormat,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// 集在文件名里的写法，语义同 [SeasonFormat]；没有罗马数字那一档。

@ProviderFor(EpisodeFormat)
final episodeFormatProvider = EpisodeFormatProvider._();

/// 集在文件名里的写法，语义同 [SeasonFormat]；没有罗马数字那一档。
final class EpisodeFormatProvider
    extends $NotifierProvider<EpisodeFormat, TVNumberFormat> {
  /// 集在文件名里的写法，语义同 [SeasonFormat]；没有罗马数字那一档。
  EpisodeFormatProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'episodeFormatProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$episodeFormatHash();

  @$internal
  @override
  EpisodeFormat create() => EpisodeFormat();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TVNumberFormat value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TVNumberFormat>(value),
    );
  }
}

String _$episodeFormatHash() => r'f7027cd4b602accb612ab40f72bdbfcb493f0755';

/// 集在文件名里的写法，语义同 [SeasonFormat]；没有罗马数字那一档。

abstract class _$EpisodeFormat extends $Notifier<TVNumberFormat> {
  TVNumberFormat build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<TVNumberFormat, TVNumberFormat>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<TVNumberFormat, TVNumberFormat>,
              TVNumberFormat,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
