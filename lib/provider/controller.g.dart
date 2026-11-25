// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 选中状态控制器（list / grid 共用，选中跨视图保留）。

@ProviderFor(SelectionController)
final selectionControllerProvider = SelectionControllerProvider._();

/// 选中状态控制器（list / grid 共用，选中跨视图保留）。
final class SelectionControllerProvider
    extends $NotifierProvider<SelectionController, MultiSelectController> {
  /// 选中状态控制器（list / grid 共用，选中跨视图保留）。
  SelectionControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'selectionControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$selectionControllerHash();

  @$internal
  @override
  SelectionController create() => SelectionController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MultiSelectController value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MultiSelectController>(value),
    );
  }
}

String _$selectionControllerHash() =>
    r'0bd794dc7905d341024dc06b5876826ad8ddf58a';

/// 选中状态控制器（list / grid 共用，选中跨视图保留）。

abstract class _$SelectionController extends $Notifier<MultiSelectController> {
  MultiSelectController build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<MultiSelectController, MultiSelectController>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<MultiSelectController, MultiSelectController>,
              MultiSelectController,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(contentScroll)
final contentScrollProvider = ContentScrollProvider._();

final class ContentScrollProvider
    extends
        $FunctionalProvider<
          ContentScrollControllers,
          ContentScrollControllers,
          ContentScrollControllers
        >
    with $Provider<ContentScrollControllers> {
  ContentScrollProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'contentScrollProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$contentScrollHash();

  @$internal
  @override
  $ProviderElement<ContentScrollControllers> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ContentScrollControllers create(Ref ref) {
    return contentScroll(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ContentScrollControllers value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ContentScrollControllers>(value),
    );
  }
}

String _$contentScrollHash() => r'65544a604689e1aaa898dcc729b2c51a28052a9c';
