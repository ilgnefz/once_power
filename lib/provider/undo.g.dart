// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'undo.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 改名前路径：文件 id → 原路径，撤销时靠它搬回去。
///
/// 只在第一次改名时记一次：连着改两次再撤销，应该回到最初的位置，而不是
/// 上一次的名字。放在内存里而不是存档里 —— 重启后列表会重新扫描，id 全是
/// 新的，存下来也对不上任何条目。
///
/// 单独抽成 provider 是为了让底部撤销按钮知道「有没有东西可撤」：空表时
/// 按钮整个不出现。

@ProviderFor(OriginPaths)
final originPathsProvider = OriginPathsProvider._();

/// 改名前路径：文件 id → 原路径，撤销时靠它搬回去。
///
/// 只在第一次改名时记一次：连着改两次再撤销，应该回到最初的位置，而不是
/// 上一次的名字。放在内存里而不是存档里 —— 重启后列表会重新扫描，id 全是
/// 新的，存下来也对不上任何条目。
///
/// 单独抽成 provider 是为了让底部撤销按钮知道「有没有东西可撤」：空表时
/// 按钮整个不出现。
final class OriginPathsProvider
    extends $NotifierProvider<OriginPaths, Map<String, String>> {
  /// 改名前路径：文件 id → 原路径，撤销时靠它搬回去。
  ///
  /// 只在第一次改名时记一次：连着改两次再撤销，应该回到最初的位置，而不是
  /// 上一次的名字。放在内存里而不是存档里 —— 重启后列表会重新扫描，id 全是
  /// 新的，存下来也对不上任何条目。
  ///
  /// 单独抽成 provider 是为了让底部撤销按钮知道「有没有东西可撤」：空表时
  /// 按钮整个不出现。
  OriginPathsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'originPathsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$originPathsHash();

  @$internal
  @override
  OriginPaths create() => OriginPaths();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, String>>(value),
    );
  }
}

String _$originPathsHash() => r'c2336f3f9e627db3bead8b6e30d0842e8f5e9535';

/// 改名前路径：文件 id → 原路径，撤销时靠它搬回去。
///
/// 只在第一次改名时记一次：连着改两次再撤销，应该回到最初的位置，而不是
/// 上一次的名字。放在内存里而不是存档里 —— 重启后列表会重新扫描，id 全是
/// 新的，存下来也对不上任何条目。
///
/// 单独抽成 provider 是为了让底部撤销按钮知道「有没有东西可撤」：空表时
/// 按钮整个不出现。

abstract class _$OriginPaths extends $Notifier<Map<String, String>> {
  Map<String, String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Map<String, String>, Map<String, String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Map<String, String>, Map<String, String>>,
              Map<String, String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
