// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'elapsed.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 底部「用时」的唯一来源。
///
/// 扫描、重命名、撤销都是能跑上几秒到几分钟的长任务，谁开始谁重置，
/// 跑完定格。之前这个值存在扫描状态里，重命名结束后底部还停在扫描用的
/// 那几秒 —— 用户看到的时间和他刚才等的时间对不上。
///
/// keepAlive：计时器要跨页面存活，重命名在弹窗关掉之后才跑完。

@ProviderFor(Elapsed)
final elapsedProvider = ElapsedProvider._();

/// 底部「用时」的唯一来源。
///
/// 扫描、重命名、撤销都是能跑上几秒到几分钟的长任务，谁开始谁重置，
/// 跑完定格。之前这个值存在扫描状态里，重命名结束后底部还停在扫描用的
/// 那几秒 —— 用户看到的时间和他刚才等的时间对不上。
///
/// keepAlive：计时器要跨页面存活，重命名在弹窗关掉之后才跑完。
final class ElapsedProvider extends $NotifierProvider<Elapsed, Duration> {
  /// 底部「用时」的唯一来源。
  ///
  /// 扫描、重命名、撤销都是能跑上几秒到几分钟的长任务，谁开始谁重置，
  /// 跑完定格。之前这个值存在扫描状态里，重命名结束后底部还停在扫描用的
  /// 那几秒 —— 用户看到的时间和他刚才等的时间对不上。
  ///
  /// keepAlive：计时器要跨页面存活，重命名在弹窗关掉之后才跑完。
  ElapsedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'elapsedProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$elapsedHash();

  @$internal
  @override
  Elapsed create() => Elapsed();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Duration value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Duration>(value),
    );
  }
}

String _$elapsedHash() => r'b297fdb01158b103a21773ea82cc3b8e4439f15b';

/// 底部「用时」的唯一来源。
///
/// 扫描、重命名、撤销都是能跑上几秒到几分钟的长任务，谁开始谁重置，
/// 跑完定格。之前这个值存在扫描状态里，重命名结束后底部还停在扫描用的
/// 那几秒 —— 用户看到的时间和他刚才等的时间对不上。
///
/// keepAlive：计时器要跨页面存活，重命名在弹窗关掉之后才跑完。

abstract class _$Elapsed extends $Notifier<Duration> {
  Duration build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Duration, Duration>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Duration, Duration>,
              Duration,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
