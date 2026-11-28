// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'switch.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(CurrentMode)
final currentModeProvider = CurrentModeProvider._();

final class CurrentModeProvider
    extends $NotifierProvider<CurrentMode, FunctionMode> {
  CurrentModeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentModeProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentModeHash();

  @$internal
  @override
  CurrentMode create() => CurrentMode();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FunctionMode value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FunctionMode>(value),
    );
  }
}

String _$currentModeHash() => r'3f7e5c1085f36aeeb86ef1594188eeee14f68571';

abstract class _$CurrentMode extends $Notifier<FunctionMode> {
  FunctionMode build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<FunctionMode, FunctionMode>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<FunctionMode, FunctionMode>,
              FunctionMode,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(CurrentDate)
final currentDateProvider = CurrentDateProvider._();

final class CurrentDateProvider
    extends $NotifierProvider<CurrentDate, DateType> {
  CurrentDateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentDateProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentDateHash();

  @$internal
  @override
  CurrentDate create() => CurrentDate();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateType value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateType>(value),
    );
  }
}

String _$currentDateHash() => r'045d549a1cd4c4e017a466b2fe2c3f9d601495b7';

abstract class _$CurrentDate extends $Notifier<DateType> {
  DateType build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<DateType, DateType>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DateType, DateType>,
              DateType,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(CurrentOrganize)
final currentOrganizeProvider = CurrentOrganizeProvider._();

final class CurrentOrganizeProvider
    extends $NotifierProvider<CurrentOrganize, OrganizeMode> {
  CurrentOrganizeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentOrganizeProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentOrganizeHash();

  @$internal
  @override
  CurrentOrganize create() => CurrentOrganize();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OrganizeMode value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OrganizeMode>(value),
    );
  }
}

String _$currentOrganizeHash() => r'dca6a28d665d56a9b77764289c4ee58fd3dee544';

abstract class _$CurrentOrganize extends $Notifier<OrganizeMode> {
  OrganizeMode build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<OrganizeMode, OrganizeMode>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<OrganizeMode, OrganizeMode>,
              OrganizeMode,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(CurrentSort)
final currentSortProvider = CurrentSortProvider._();

final class CurrentSortProvider
    extends $NotifierProvider<CurrentSort, SortType> {
  CurrentSortProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentSortProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentSortHash();

  @$internal
  @override
  CurrentSort create() => CurrentSort();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SortType value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SortType>(value),
    );
  }
}

String _$currentSortHash() => r'5201bbff8d1e91693db5c66316524e91af29ecc1';

abstract class _$CurrentSort extends $Notifier<SortType> {
  SortType build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SortType, SortType>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SortType, SortType>,
              SortType,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// 名称排序时把英文/西文名放在前面、汉字和假名放到后面一组。
///
/// 默认开启：系统文件管理器都是这个顺序，而 ICU 的 `zh` 规则把汉字整个提到
/// 拉丁之前（`苹果` 排在 `apple` 前），不分组的话英文名永远沉底。

@ProviderFor(LatinFirst)
final latinFirstProvider = LatinFirstProvider._();

/// 名称排序时把英文/西文名放在前面、汉字和假名放到后面一组。
///
/// 默认开启：系统文件管理器都是这个顺序，而 ICU 的 `zh` 规则把汉字整个提到
/// 拉丁之前（`苹果` 排在 `apple` 前），不分组的话英文名永远沉底。
final class LatinFirstProvider extends $NotifierProvider<LatinFirst, bool> {
  /// 名称排序时把英文/西文名放在前面、汉字和假名放到后面一组。
  ///
  /// 默认开启：系统文件管理器都是这个顺序，而 ICU 的 `zh` 规则把汉字整个提到
  /// 拉丁之前（`苹果` 排在 `apple` 前），不分组的话英文名永远沉底。
  LatinFirstProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'latinFirstProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$latinFirstHash();

  @$internal
  @override
  LatinFirst create() => LatinFirst();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$latinFirstHash() => r'2ae7c8fc46ef2945ebbaa180906071027a29b5f0';

/// 名称排序时把英文/西文名放在前面、汉字和假名放到后面一组。
///
/// 默认开启：系统文件管理器都是这个顺序，而 ICU 的 `zh` 规则把汉字整个提到
/// 拉丁之前（`苹果` 排在 `apple` 前），不分组的话英文名永远沉底。

abstract class _$LatinFirst extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(CurrentTheme)
final currentThemeProvider = CurrentThemeProvider._();

final class CurrentThemeProvider
    extends $NotifierProvider<CurrentTheme, ThemeType> {
  CurrentThemeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentThemeProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentThemeHash();

  @$internal
  @override
  CurrentTheme create() => CurrentTheme();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ThemeType value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ThemeType>(value),
    );
  }
}

String _$currentThemeHash() => r'29ffbbd9c9d2dd73ebeb1f461cfe0d0d80ca8d2e';

abstract class _$CurrentTheme extends $Notifier<ThemeType> {
  ThemeType build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ThemeType, ThemeType>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ThemeType, ThemeType>,
              ThemeType,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
