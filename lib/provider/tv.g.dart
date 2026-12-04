// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tv.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 拖动 / 改名 / 保留空组的结果，跟着**这一批视频**走，只活在内存里。
///
/// 不落盘是有意的：改名、顺序、空分组这些只在「当前这批文件」里才有意义
/// （分组 id 是「类别|标题|季」拼的，「其他视频」这种 id 还固定不变），存到
/// 磁盘上就会跟着到下批视频、甚至重启之后——删干净列表、重新拖一批进来，
/// 名字还是上一批的。列表一清空就整份丢掉，重启自然也没有。
///
/// 用 keepAlive 是因为它跟「文件列表」而不是某个 widget 绑定：影视视图一卸载
/// 就清空的话，用户切去改个日期再回来，刚拖好的顺序就白排了。

@ProviderFor(TvGroupLayout)
final tvGroupLayoutProvider = TvGroupLayoutProvider._();

/// 拖动 / 改名 / 保留空组的结果，跟着**这一批视频**走，只活在内存里。
///
/// 不落盘是有意的：改名、顺序、空分组这些只在「当前这批文件」里才有意义
/// （分组 id 是「类别|标题|季」拼的，「其他视频」这种 id 还固定不变），存到
/// 磁盘上就会跟着到下批视频、甚至重启之后——删干净列表、重新拖一批进来，
/// 名字还是上一批的。列表一清空就整份丢掉，重启自然也没有。
///
/// 用 keepAlive 是因为它跟「文件列表」而不是某个 widget 绑定：影视视图一卸载
/// 就清空的话，用户切去改个日期再回来，刚拖好的顺序就白排了。
final class TvGroupLayoutProvider
    extends $NotifierProvider<TvGroupLayout, TVLayout> {
  /// 拖动 / 改名 / 保留空组的结果，跟着**这一批视频**走，只活在内存里。
  ///
  /// 不落盘是有意的：改名、顺序、空分组这些只在「当前这批文件」里才有意义
  /// （分组 id 是「类别|标题|季」拼的，「其他视频」这种 id 还固定不变），存到
  /// 磁盘上就会跟着到下批视频、甚至重启之后——删干净列表、重新拖一批进来，
  /// 名字还是上一批的。列表一清空就整份丢掉，重启自然也没有。
  ///
  /// 用 keepAlive 是因为它跟「文件列表」而不是某个 widget 绑定：影视视图一卸载
  /// 就清空的话，用户切去改个日期再回来，刚拖好的顺序就白排了。
  TvGroupLayoutProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tvGroupLayoutProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tvGroupLayoutHash();

  @$internal
  @override
  TvGroupLayout create() => TvGroupLayout();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TVLayout value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TVLayout>(value),
    );
  }
}

String _$tvGroupLayoutHash() => r'2996ae1e4ed2e9e414ba4a945abaacb0edb12f7f';

/// 拖动 / 改名 / 保留空组的结果，跟着**这一批视频**走，只活在内存里。
///
/// 不落盘是有意的：改名、顺序、空分组这些只在「当前这批文件」里才有意义
/// （分组 id 是「类别|标题|季」拼的，「其他视频」这种 id 还固定不变），存到
/// 磁盘上就会跟着到下批视频、甚至重启之后——删干净列表、重新拖一批进来，
/// 名字还是上一批的。列表一清空就整份丢掉，重启自然也没有。
///
/// 用 keepAlive 是因为它跟「文件列表」而不是某个 widget 绑定：影视视图一卸载
/// 就清空的话，用户切去改个日期再回来，刚拖好的顺序就白排了。

abstract class _$TvGroupLayout extends $Notifier<TVLayout> {
  TVLayout build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<TVLayout, TVLayout>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<TVLayout, TVLayout>,
              TVLayout,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// 当前的分组结果：文件名解析 + 用户拖出来的顺序 / 改派 / 保留的空分组。
///
/// 跟着 [sortListProvider] 走而不是 [fileListProvider]：用户选了「名称升序」
/// 就该按名称排出来的先后分组（同一部剧的集数也就顺了）。

@ProviderFor(tvGroups)
final tvGroupsProvider = TvGroupsProvider._();

/// 当前的分组结果：文件名解析 + 用户拖出来的顺序 / 改派 / 保留的空分组。
///
/// 跟着 [sortListProvider] 走而不是 [fileListProvider]：用户选了「名称升序」
/// 就该按名称排出来的先后分组（同一部剧的集数也就顺了）。

final class TvGroupsProvider
    extends $FunctionalProvider<List<TVGroup>, List<TVGroup>, List<TVGroup>>
    with $Provider<List<TVGroup>> {
  /// 当前的分组结果：文件名解析 + 用户拖出来的顺序 / 改派 / 保留的空分组。
  ///
  /// 跟着 [sortListProvider] 走而不是 [fileListProvider]：用户选了「名称升序」
  /// 就该按名称排出来的先后分组（同一部剧的集数也就顺了）。
  TvGroupsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tvGroupsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tvGroupsHash();

  @$internal
  @override
  $ProviderElement<List<TVGroup>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  List<TVGroup> create(Ref ref) {
    return tvGroups(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<TVGroup> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<TVGroup>>(value),
    );
  }
}

String _$tvGroupsHash() => r'dcf04eab817de4e8c5d12ce52fc781a8c006ed4c';

/// 疑似「几季混放在一个文件夹里」的分组。
///
/// 只给分组标题栏加一个提示入口，不会自动改分组。用户确认拆分后写进
/// `TVLayout.moved`，这个 provider 会跟着重算，原组消失后提示自然没了。

@ProviderFor(tvMixHints)
final tvMixHintsProvider = TvMixHintsProvider._();

/// 疑似「几季混放在一个文件夹里」的分组。
///
/// 只给分组标题栏加一个提示入口，不会自动改分组。用户确认拆分后写进
/// `TVLayout.moved`，这个 provider 会跟着重算，原组消失后提示自然没了。

final class TvMixHintsProvider
    extends
        $FunctionalProvider<List<TVMixHint>, List<TVMixHint>, List<TVMixHint>>
    with $Provider<List<TVMixHint>> {
  /// 疑似「几季混放在一个文件夹里」的分组。
  ///
  /// 只给分组标题栏加一个提示入口，不会自动改分组。用户确认拆分后写进
  /// `TVLayout.moved`，这个 provider 会跟着重算，原组消失后提示自然没了。
  TvMixHintsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tvMixHintsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tvMixHintsHash();

  @$internal
  @override
  $ProviderElement<List<TVMixHint>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  List<TVMixHint> create(Ref ref) {
    return tvMixHints(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<TVMixHint> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<TVMixHint>>(value),
    );
  }
}

String _$tvMixHintsHash() => r'9f44bb533007b0353c20662319892dd2ca3116c0';

/// 某个分组**此刻**的显示名。
///
/// 影视视图之外要用分组名（`TVAction` 里按名字去 TMDB 查资料、通知卡里报
/// 进度）就走这个：`ref.watch(tvGroupNameProvider(id))` 会跟着改名 / 重新分组
/// 一起刷新。别用 `ref.read(tvGroupsProvider)` 抓一份快照——改名之后那份就
/// 过期了，查出来的还是旧名字。

@ProviderFor(tvGroupName)
final tvGroupNameProvider = TvGroupNameFamily._();

/// 某个分组**此刻**的显示名。
///
/// 影视视图之外要用分组名（`TVAction` 里按名字去 TMDB 查资料、通知卡里报
/// 进度）就走这个：`ref.watch(tvGroupNameProvider(id))` 会跟着改名 / 重新分组
/// 一起刷新。别用 `ref.read(tvGroupsProvider)` 抓一份快照——改名之后那份就
/// 过期了，查出来的还是旧名字。

final class TvGroupNameProvider
    extends $FunctionalProvider<String, String, String>
    with $Provider<String> {
  /// 某个分组**此刻**的显示名。
  ///
  /// 影视视图之外要用分组名（`TVAction` 里按名字去 TMDB 查资料、通知卡里报
  /// 进度）就走这个：`ref.watch(tvGroupNameProvider(id))` 会跟着改名 / 重新分组
  /// 一起刷新。别用 `ref.read(tvGroupsProvider)` 抓一份快照——改名之后那份就
  /// 过期了，查出来的还是旧名字。
  TvGroupNameProvider._({
    required TvGroupNameFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'tvGroupNameProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$tvGroupNameHash();

  @override
  String toString() {
    return r'tvGroupNameProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<String> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String create(Ref ref) {
    final argument = this.argument as String;
    return tvGroupName(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is TvGroupNameProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$tvGroupNameHash() => r'df07bd5b89e18381696af6810fda51b2d4cc4544';

/// 某个分组**此刻**的显示名。
///
/// 影视视图之外要用分组名（`TVAction` 里按名字去 TMDB 查资料、通知卡里报
/// 进度）就走这个：`ref.watch(tvGroupNameProvider(id))` 会跟着改名 / 重新分组
/// 一起刷新。别用 `ref.read(tvGroupsProvider)` 抓一份快照——改名之后那份就
/// 过期了，查出来的还是旧名字。

final class TvGroupNameFamily extends $Family
    with $FunctionalFamilyOverride<String, String> {
  TvGroupNameFamily._()
    : super(
        retry: null,
        name: r'tvGroupNameProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// 某个分组**此刻**的显示名。
  ///
  /// 影视视图之外要用分组名（`TVAction` 里按名字去 TMDB 查资料、通知卡里报
  /// 进度）就走这个：`ref.watch(tvGroupNameProvider(id))` 会跟着改名 / 重新分组
  /// 一起刷新。别用 `ref.read(tvGroupsProvider)` 抓一份快照——改名之后那份就
  /// 过期了，查出来的还是旧名字。

  TvGroupNameProvider call(String id) =>
      TvGroupNameProvider._(argument: id, from: this);

  @override
  String toString() => r'tvGroupNameProvider';
}
