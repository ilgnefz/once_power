// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'advance.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 当前的高级菜单（按执行顺序），和用户保存的预设。
///
/// 存成 JSON 字符串而不是字符串列表：菜单是嵌套结构，拆平了反而要自己
/// 定一套格式。存档坏了就当作空的 —— 高级菜单丢一条比整个面板打不开强。
///
/// `keepAlive`：重算发生在防抖定时器里，那时面板可能已经重建过一次，
/// 不能让它每次都从存储里重读一遍。

@ProviderFor(AdvanceMenuList)
final advanceMenuListProvider = AdvanceMenuListProvider._();

/// 当前的高级菜单（按执行顺序），和用户保存的预设。
///
/// 存成 JSON 字符串而不是字符串列表：菜单是嵌套结构，拆平了反而要自己
/// 定一套格式。存档坏了就当作空的 —— 高级菜单丢一条比整个面板打不开强。
///
/// `keepAlive`：重算发生在防抖定时器里，那时面板可能已经重建过一次，
/// 不能让它每次都从存储里重读一遍。
final class AdvanceMenuListProvider
    extends $NotifierProvider<AdvanceMenuList, List<AdvanceMenuModel>> {
  /// 当前的高级菜单（按执行顺序），和用户保存的预设。
  ///
  /// 存成 JSON 字符串而不是字符串列表：菜单是嵌套结构，拆平了反而要自己
  /// 定一套格式。存档坏了就当作空的 —— 高级菜单丢一条比整个面板打不开强。
  ///
  /// `keepAlive`：重算发生在防抖定时器里，那时面板可能已经重建过一次，
  /// 不能让它每次都从存储里重读一遍。
  AdvanceMenuListProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'advanceMenuListProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$advanceMenuListHash();

  @$internal
  @override
  AdvanceMenuList create() => AdvanceMenuList();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<AdvanceMenuModel> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<AdvanceMenuModel>>(value),
    );
  }
}

String _$advanceMenuListHash() => r'1a5cf2adcdc4b64ebf92c16069056f48a84299c0';

/// 当前的高级菜单（按执行顺序），和用户保存的预设。
///
/// 存成 JSON 字符串而不是字符串列表：菜单是嵌套结构，拆平了反而要自己
/// 定一套格式。存档坏了就当作空的 —— 高级菜单丢一条比整个面板打不开强。
///
/// `keepAlive`：重算发生在防抖定时器里，那时面板可能已经重建过一次，
/// 不能让它每次都从存储里重读一遍。

abstract class _$AdvanceMenuList extends $Notifier<List<AdvanceMenuModel>> {
  List<AdvanceMenuModel> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<List<AdvanceMenuModel>, List<AdvanceMenuModel>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<AdvanceMenuModel>, List<AdvanceMenuModel>>,
              List<AdvanceMenuModel>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(AdvancePresetList)
final advancePresetListProvider = AdvancePresetListProvider._();

final class AdvancePresetListProvider
    extends $NotifierProvider<AdvancePresetList, List<AdvancePreset>> {
  AdvancePresetListProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'advancePresetListProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$advancePresetListHash();

  @$internal
  @override
  AdvancePresetList create() => AdvancePresetList();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<AdvancePreset> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<AdvancePreset>>(value),
    );
  }
}

String _$advancePresetListHash() => r'5955da0f72bf26fd40510ef4fa48084873a91b24';

abstract class _$AdvancePresetList extends $Notifier<List<AdvancePreset>> {
  List<AdvancePreset> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<AdvancePreset>, List<AdvancePreset>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<AdvancePreset>, List<AdvancePreset>>,
              List<AdvancePreset>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// 当前菜单来自哪个预设；空字符串表示「已经不是原样的某一套了」。
///
/// 只影响标题显示，但也要存：菜单列表本身是存下来的，重启后不存名字的话，
/// 面板还是那几条指令、标题却变回光秃秃的条数，用户就不知道这是哪一套。

@ProviderFor(CurrentPresetName)
final currentPresetNameProvider = CurrentPresetNameProvider._();

/// 当前菜单来自哪个预设；空字符串表示「已经不是原样的某一套了」。
///
/// 只影响标题显示，但也要存：菜单列表本身是存下来的，重启后不存名字的话，
/// 面板还是那几条指令、标题却变回光秃秃的条数，用户就不知道这是哪一套。
final class CurrentPresetNameProvider
    extends $NotifierProvider<CurrentPresetName, String> {
  /// 当前菜单来自哪个预设；空字符串表示「已经不是原样的某一套了」。
  ///
  /// 只影响标题显示，但也要存：菜单列表本身是存下来的，重启后不存名字的话，
  /// 面板还是那几条指令、标题却变回光秃秃的条数，用户就不知道这是哪一套。
  CurrentPresetNameProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentPresetNameProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentPresetNameHash();

  @$internal
  @override
  CurrentPresetName create() => CurrentPresetName();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$currentPresetNameHash() => r'7d2358313479c4f661a7913dc832aa06a8e65237';

/// 当前菜单来自哪个预设；空字符串表示「已经不是原样的某一套了」。
///
/// 只影响标题显示，但也要存：菜单列表本身是存下来的，重启后不存名字的话，
/// 面板还是那几条指令、标题却变回光秃秃的条数，用户就不知道这是哪一套。

abstract class _$CurrentPresetName extends $Notifier<String> {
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
