// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'date.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 日期页的表单状态。和旧版一样只在页面存活期间保留：退出再进来是干净的。

@ProviderFor(FileDateProperty)
final fileDatePropertyProvider = FileDatePropertyProvider._();

/// 日期页的表单状态。和旧版一样只在页面存活期间保留：退出再进来是干净的。
final class FileDatePropertyProvider
    extends $NotifierProvider<FileDateProperty, DateProperty> {
  /// 日期页的表单状态。和旧版一样只在页面存活期间保留：退出再进来是干净的。
  FileDatePropertyProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'fileDatePropertyProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$fileDatePropertyHash();

  @$internal
  @override
  FileDateProperty create() => FileDateProperty();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateProperty value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateProperty>(value),
    );
  }
}

String _$fileDatePropertyHash() => r'1637225792024433b002cbff91407ef26aef9fc2';

/// 日期页的表单状态。和旧版一样只在页面存活期间保留：退出再进来是干净的。

abstract class _$FileDateProperty extends $Notifier<DateProperty> {
  DateProperty build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<DateProperty, DateProperty>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DateProperty, DateProperty>,
              DateProperty,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
