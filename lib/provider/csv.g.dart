// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'csv.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 上传文件解析出来的「原名 → 新名」映射表。
///
/// 非空即代表当前处于 CSV 改名模式：底部按钮高亮，重命名结果只按这张表算。

@ProviderFor(CSVData)
final cSVDataProvider = CSVDataProvider._();

/// 上传文件解析出来的「原名 → 新名」映射表。
///
/// 非空即代表当前处于 CSV 改名模式：底部按钮高亮，重命名结果只按这张表算。
final class CSVDataProvider
    extends $NotifierProvider<CSVData, List<CSVRenameInfo>> {
  /// 上传文件解析出来的「原名 → 新名」映射表。
  ///
  /// 非空即代表当前处于 CSV 改名模式：底部按钮高亮，重命名结果只按这张表算。
  CSVDataProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cSVDataProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cSVDataHash();

  @$internal
  @override
  CSVData create() => CSVData();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<CSVRenameInfo> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<CSVRenameInfo>>(value),
    );
  }
}

String _$cSVDataHash() => r'2db9c9fd6e6e4b67f2700ef7e63a4babaf182b1b';

/// 上传文件解析出来的「原名 → 新名」映射表。
///
/// 非空即代表当前处于 CSV 改名模式：底部按钮高亮，重命名结果只按这张表算。

abstract class _$CSVData extends $Notifier<List<CSVRenameInfo>> {
  List<CSVRenameInfo> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<CSVRenameInfo>, List<CSVRenameInfo>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<CSVRenameInfo>, List<CSVRenameInfo>>,
              List<CSVRenameInfo>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// 用哪一列当「原名」去匹配文件：A（默认）或 B。

@ProviderFor(CSVNameColumn)
final cSVNameColumnProvider = CSVNameColumnProvider._();

/// 用哪一列当「原名」去匹配文件：A（默认）或 B。
final class CSVNameColumnProvider
    extends $NotifierProvider<CSVNameColumn, String> {
  /// 用哪一列当「原名」去匹配文件：A（默认）或 B。
  CSVNameColumnProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cSVNameColumnProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cSVNameColumnHash();

  @$internal
  @override
  CSVNameColumn create() => CSVNameColumn();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$cSVNameColumnHash() => r'6c198e17bed68d7487d8a79f7c66b5d18276824c';

/// 用哪一列当「原名」去匹配文件：A（默认）或 B。

abstract class _$CSVNameColumn extends $Notifier<String> {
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

/// 改名时是否去掉扩展名。

@ProviderFor(DeleteExtension)
final deleteExtensionProvider = DeleteExtensionProvider._();

/// 改名时是否去掉扩展名。
final class DeleteExtensionProvider
    extends $NotifierProvider<DeleteExtension, bool> {
  /// 改名时是否去掉扩展名。
  DeleteExtensionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deleteExtensionProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deleteExtensionHash();

  @$internal
  @override
  DeleteExtension create() => DeleteExtension();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$deleteExtensionHash() => r'09db8e79e2e4b46e25faacc0bbc459712871ff1b';

/// 改名时是否去掉扩展名。

abstract class _$DeleteExtension extends $Notifier<bool> {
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

/// 匹配时把扩展名一起算进原名。

@ProviderFor(MatchExtension)
final matchExtensionProvider = MatchExtensionProvider._();

/// 匹配时把扩展名一起算进原名。
final class MatchExtensionProvider
    extends $NotifierProvider<MatchExtension, bool> {
  /// 匹配时把扩展名一起算进原名。
  MatchExtensionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'matchExtensionProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$matchExtensionHash();

  @$internal
  @override
  MatchExtension create() => MatchExtension();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$matchExtensionHash() => r'a4200aa8445b6f9ba28f600df2ec8f3c5b7df33e';

/// 匹配时把扩展名一起算进原名。

abstract class _$MatchExtension extends $Notifier<bool> {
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
