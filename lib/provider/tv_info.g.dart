// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tv_info.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 每个分组查到的影视资料和选中项，跟着**这一批视频**活在内存里。
///
/// 这里不存分组名 / 选中项：那些是这一批文件的状态，存下来只会把上一批的
/// 片名套到新拖进来的文件上。持久化的只有查询候选和详情两份缓存（见
/// [readTVInfoCache] / [readTVInfoDetail]），跟内存态分开。

@ProviderFor(TvInfoGroups)
final tvInfoGroupsProvider = TvInfoGroupsProvider._();

/// 每个分组查到的影视资料和选中项，跟着**这一批视频**活在内存里。
///
/// 这里不存分组名 / 选中项：那些是这一批文件的状态，存下来只会把上一批的
/// 片名套到新拖进来的文件上。持久化的只有查询候选和详情两份缓存（见
/// [readTVInfoCache] / [readTVInfoDetail]），跟内存态分开。
final class TvInfoGroupsProvider
    extends $NotifierProvider<TvInfoGroups, Map<String, TVInfoState>> {
  /// 每个分组查到的影视资料和选中项，跟着**这一批视频**活在内存里。
  ///
  /// 这里不存分组名 / 选中项：那些是这一批文件的状态，存下来只会把上一批的
  /// 片名套到新拖进来的文件上。持久化的只有查询候选和详情两份缓存（见
  /// [readTVInfoCache] / [readTVInfoDetail]），跟内存态分开。
  TvInfoGroupsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tvInfoGroupsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tvInfoGroupsHash();

  @$internal
  @override
  TvInfoGroups create() => TvInfoGroups();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, TVInfoState> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, TVInfoState>>(value),
    );
  }
}

String _$tvInfoGroupsHash() => r'514f9d9545a865760ab9de938d536aad685cbe64';

/// 每个分组查到的影视资料和选中项，跟着**这一批视频**活在内存里。
///
/// 这里不存分组名 / 选中项：那些是这一批文件的状态，存下来只会把上一批的
/// 片名套到新拖进来的文件上。持久化的只有查询候选和详情两份缓存（见
/// [readTVInfoCache] / [readTVInfoDetail]），跟内存态分开。

abstract class _$TvInfoGroups extends $Notifier<Map<String, TVInfoState>> {
  Map<String, TVInfoState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<Map<String, TVInfoState>, Map<String, TVInfoState>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Map<String, TVInfoState>, Map<String, TVInfoState>>,
              Map<String, TVInfoState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// 某组此刻选中的那一条；没查 / 没选是 null。
///
/// 影视视图之外要拿这个结果（比如把选中条目的片名写回文件名）就走它，
/// 别 `read` 一份快照——用户改选之后那份就过期了。

@ProviderFor(selectedTVInfo)
final selectedTVInfoProvider = SelectedTVInfoFamily._();

/// 某组此刻选中的那一条；没查 / 没选是 null。
///
/// 影视视图之外要拿这个结果（比如把选中条目的片名写回文件名）就走它，
/// 别 `read` 一份快照——用户改选之后那份就过期了。

final class SelectedTVInfoProvider
    extends $FunctionalProvider<TVInfo?, TVInfo?, TVInfo?>
    with $Provider<TVInfo?> {
  /// 某组此刻选中的那一条；没查 / 没选是 null。
  ///
  /// 影视视图之外要拿这个结果（比如把选中条目的片名写回文件名）就走它，
  /// 别 `read` 一份快照——用户改选之后那份就过期了。
  SelectedTVInfoProvider._({
    required SelectedTVInfoFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'selectedTVInfoProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$selectedTVInfoHash();

  @override
  String toString() {
    return r'selectedTVInfoProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<TVInfo?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TVInfo? create(Ref ref) {
    final argument = this.argument as String;
    return selectedTVInfo(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TVInfo? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TVInfo?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is SelectedTVInfoProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$selectedTVInfoHash() => r'e7bd0d6aa6308d6d5699ff33aeefa10d9021f57d';

/// 某组此刻选中的那一条；没查 / 没选是 null。
///
/// 影视视图之外要拿这个结果（比如把选中条目的片名写回文件名）就走它，
/// 别 `read` 一份快照——用户改选之后那份就过期了。

final class SelectedTVInfoFamily extends $Family
    with $FunctionalFamilyOverride<TVInfo?, String> {
  SelectedTVInfoFamily._()
    : super(
        retry: null,
        name: r'selectedTVInfoProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// 某组此刻选中的那一条；没查 / 没选是 null。
  ///
  /// 影视视图之外要拿这个结果（比如把选中条目的片名写回文件名）就走它，
  /// 别 `read` 一份快照——用户改选之后那份就过期了。

  SelectedTVInfoProvider call(String groupId) =>
      SelectedTVInfoProvider._(argument: groupId, from: this);

  @override
  String toString() => r'selectedTVInfoProvider';
}

/// 影视资料的语言偏好（TMDB 的 `language`）。
///
/// 存储仍然是唯一真相，查询端照旧直接读 [currentTVInfoLanguage]；这个 provider
/// 只是让设置页能被「别处改了这个值」通知到 —— 通用页切界面语言时会顺手改写
/// 偏好（见 `view/setting/general.dart`），影视资料页得跟着显示新值，别还写着
/// 旧的那个。

@ProviderFor(TvInfoLanguage)
final tvInfoLanguageProvider = TvInfoLanguageProvider._();

/// 影视资料的语言偏好（TMDB 的 `language`）。
///
/// 存储仍然是唯一真相，查询端照旧直接读 [currentTVInfoLanguage]；这个 provider
/// 只是让设置页能被「别处改了这个值」通知到 —— 通用页切界面语言时会顺手改写
/// 偏好（见 `view/setting/general.dart`），影视资料页得跟着显示新值，别还写着
/// 旧的那个。
final class TvInfoLanguageProvider
    extends $NotifierProvider<TvInfoLanguage, String> {
  /// 影视资料的语言偏好（TMDB 的 `language`）。
  ///
  /// 存储仍然是唯一真相，查询端照旧直接读 [currentTVInfoLanguage]；这个 provider
  /// 只是让设置页能被「别处改了这个值」通知到 —— 通用页切界面语言时会顺手改写
  /// 偏好（见 `view/setting/general.dart`），影视资料页得跟着显示新值，别还写着
  /// 旧的那个。
  TvInfoLanguageProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tvInfoLanguageProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tvInfoLanguageHash();

  @$internal
  @override
  TvInfoLanguage create() => TvInfoLanguage();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$tvInfoLanguageHash() => r'360aaa4bbc4a33511b6cc7aadae5352f6b7e024f';

/// 影视资料的语言偏好（TMDB 的 `language`）。
///
/// 存储仍然是唯一真相，查询端照旧直接读 [currentTVInfoLanguage]；这个 provider
/// 只是让设置页能被「别处改了这个值」通知到 —— 通用页切界面语言时会顺手改写
/// 偏好（见 `view/setting/general.dart`），影视资料页得跟着显示新值，别还写着
/// 旧的那个。

abstract class _$TvInfoLanguage extends $Notifier<String> {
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
