// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'scan.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// keepAlive：扫描是全局单任务，`ref.read` 创建的实例若被回收，
/// 正在跑的订阅会一起断掉。任务本身也由 Rust 侧的取消标志控制，不需要跟着页面销毁。

@ProviderFor(Scan)
final scanProvider = ScanProvider._();

/// keepAlive：扫描是全局单任务，`ref.read` 创建的实例若被回收，
/// 正在跑的订阅会一起断掉。任务本身也由 Rust 侧的取消标志控制，不需要跟着页面销毁。
final class ScanProvider extends $NotifierProvider<Scan, ScanState> {
  /// keepAlive：扫描是全局单任务，`ref.read` 创建的实例若被回收，
  /// 正在跑的订阅会一起断掉。任务本身也由 Rust 侧的取消标志控制，不需要跟着页面销毁。
  ScanProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'scanProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$scanHash();

  @$internal
  @override
  Scan create() => Scan();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ScanState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ScanState>(value),
    );
  }
}

String _$scanHash() => r'2b09b0b3d3db103b7da7142a28fd8430d6522769';

/// keepAlive：扫描是全局单任务，`ref.read` 创建的实例若被回收，
/// 正在跑的订阅会一起断掉。任务本身也由 Rust 侧的取消标志控制，不需要跟着页面销毁。

abstract class _$Scan extends $Notifier<ScanState> {
  ScanState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ScanState, ScanState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ScanState, ScanState>,
              ScanState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
