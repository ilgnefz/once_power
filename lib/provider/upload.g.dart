// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'upload.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 前缀输入框上传的 txt：按行取用，输入框里只显示文件名。
///
/// 不持久化：这是本次运行的一批数据，重开软件就没了（和旧版一致）。

@ProviderFor(PrefixUploadMark)
final prefixUploadMarkProvider = PrefixUploadMarkProvider._();

/// 前缀输入框上传的 txt：按行取用，输入框里只显示文件名。
///
/// 不持久化：这是本次运行的一批数据，重开软件就没了（和旧版一致）。
final class PrefixUploadMarkProvider
    extends $NotifierProvider<PrefixUploadMark, UploadMarkInfo?> {
  /// 前缀输入框上传的 txt：按行取用，输入框里只显示文件名。
  ///
  /// 不持久化：这是本次运行的一批数据，重开软件就没了（和旧版一致）。
  PrefixUploadMarkProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'prefixUploadMarkProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$prefixUploadMarkHash();

  @$internal
  @override
  PrefixUploadMark create() => PrefixUploadMark();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UploadMarkInfo? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UploadMarkInfo?>(value),
    );
  }
}

String _$prefixUploadMarkHash() => r'e62311bcf5a6f74cb02cf6315e99bf1fd0df4b55';

/// 前缀输入框上传的 txt：按行取用，输入框里只显示文件名。
///
/// 不持久化：这是本次运行的一批数据，重开软件就没了（和旧版一致）。

abstract class _$PrefixUploadMark extends $Notifier<UploadMarkInfo?> {
  UploadMarkInfo? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<UploadMarkInfo?, UploadMarkInfo?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<UploadMarkInfo?, UploadMarkInfo?>,
              UploadMarkInfo?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(SuffixUploadMark)
final suffixUploadMarkProvider = SuffixUploadMarkProvider._();

final class SuffixUploadMarkProvider
    extends $NotifierProvider<SuffixUploadMark, UploadMarkInfo?> {
  SuffixUploadMarkProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'suffixUploadMarkProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$suffixUploadMarkHash();

  @$internal
  @override
  SuffixUploadMark create() => SuffixUploadMark();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UploadMarkInfo? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UploadMarkInfo?>(value),
    );
  }
}

String _$suffixUploadMarkHash() => r'dc5d18bf7dcaae7e53c3631a38c68da65b76e6cd';

abstract class _$SuffixUploadMark extends $Notifier<UploadMarkInfo?> {
  UploadMarkInfo? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<UploadMarkInfo?, UploadMarkInfo?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<UploadMarkInfo?, UploadMarkInfo?>,
              UploadMarkInfo?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
