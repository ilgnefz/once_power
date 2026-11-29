// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'file.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(FileList)
final fileListProvider = FileListProvider._();

final class FileListProvider
    extends $NotifierProvider<FileList, List<FileInfo>> {
  FileListProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'fileListProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$fileListHash();

  @$internal
  @override
  FileList create() => FileList();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<FileInfo> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<FileInfo>>(value),
    );
  }
}

String _$fileListHash() => r'82e551a2b332f03a9fe2bcc73f421da52607c989';

abstract class _$FileList extends $Notifier<List<FileInfo>> {
  List<FileInfo> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<FileInfo>, List<FileInfo>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<FileInfo>, List<FileInfo>>,
              List<FileInfo>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// 列表的展示顺序：用户添加的顺序（默认）或按某个字段排。
///
/// 只有默认顺序直接返回原列表，其余都在副本上排序 —— 列表里的 [FileInfo]
/// 是共享对象，原地 `sort` 会改掉 provider 的状态。
///
/// 所有比较都带「名称 → 路径」兜底：`List.sort` 不保证稳定，键相同的文件每次
/// 重算顺序都可能变，而顺序又决定分类序号，看起来就是序号乱跳。
/// 路径唯一，所以兜底之后结果完全确定。

@ProviderFor(sortList)
final sortListProvider = SortListProvider._();

/// 列表的展示顺序：用户添加的顺序（默认）或按某个字段排。
///
/// 只有默认顺序直接返回原列表，其余都在副本上排序 —— 列表里的 [FileInfo]
/// 是共享对象，原地 `sort` 会改掉 provider 的状态。
///
/// 所有比较都带「名称 → 路径」兜底：`List.sort` 不保证稳定，键相同的文件每次
/// 重算顺序都可能变，而顺序又决定分类序号，看起来就是序号乱跳。
/// 路径唯一，所以兜底之后结果完全确定。

final class SortListProvider
    extends $FunctionalProvider<List<FileInfo>, List<FileInfo>, List<FileInfo>>
    with $Provider<List<FileInfo>> {
  /// 列表的展示顺序：用户添加的顺序（默认）或按某个字段排。
  ///
  /// 只有默认顺序直接返回原列表，其余都在副本上排序 —— 列表里的 [FileInfo]
  /// 是共享对象，原地 `sort` 会改掉 provider 的状态。
  ///
  /// 所有比较都带「名称 → 路径」兜底：`List.sort` 不保证稳定，键相同的文件每次
  /// 重算顺序都可能变，而顺序又决定分类序号，看起来就是序号乱跳。
  /// 路径唯一，所以兜底之后结果完全确定。
  SortListProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sortListProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sortListHash();

  @$internal
  @override
  $ProviderElement<List<FileInfo>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  List<FileInfo> create(Ref ref) {
    return sortList(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<FileInfo> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<FileInfo>>(value),
    );
  }
}

String _$sortListHash() => r'14120ab8ec1874662318fbe95e6bc2fb0391db48';

@ProviderFor(PreviewFile)
final previewFileProvider = PreviewFileProvider._();

final class PreviewFileProvider
    extends $NotifierProvider<PreviewFile, FileInfo?> {
  PreviewFileProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'previewFileProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$previewFileHash();

  @$internal
  @override
  PreviewFile create() => PreviewFile();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FileInfo? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FileInfo?>(value),
    );
  }
}

String _$previewFileHash() => r'fb928f92201239e9da8f4ef6bbf95a887ffd4ae2';

abstract class _$PreviewFile extends $Notifier<FileInfo?> {
  FileInfo? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<FileInfo?, FileInfo?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<FileInfo?, FileInfo?>,
              FileInfo?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
