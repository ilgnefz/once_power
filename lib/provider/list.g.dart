// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'list.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 每种类型有几个文件。
///
/// 顺序就是这些类型在列表里第一次出现的先后 —— 筛选菜单照这个顺序排，
/// 用户看到的就是「列表里先有的是什么类型」。没有文件的类型不出现。

@ProviderFor(typeCounts)
final typeCountsProvider = TypeCountsProvider._();

/// 每种类型有几个文件。
///
/// 顺序就是这些类型在列表里第一次出现的先后 —— 筛选菜单照这个顺序排，
/// 用户看到的就是「列表里先有的是什么类型」。没有文件的类型不出现。

final class TypeCountsProvider
    extends
        $FunctionalProvider<
          Map<FileType, int>,
          Map<FileType, int>,
          Map<FileType, int>
        >
    with $Provider<Map<FileType, int>> {
  /// 每种类型有几个文件。
  ///
  /// 顺序就是这些类型在列表里第一次出现的先后 —— 筛选菜单照这个顺序排，
  /// 用户看到的就是「列表里先有的是什么类型」。没有文件的类型不出现。
  TypeCountsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'typeCountsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$typeCountsHash();

  @$internal
  @override
  $ProviderElement<Map<FileType, int>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Map<FileType, int> create(Ref ref) {
    return typeCounts(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<FileType, int> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<FileType, int>>(value),
    );
  }
}

String _$typeCountsHash() => r'9ca13defecdf50080d48ffbedaf32833f672c36f';

/// 每种类型下出现过的扩展名，各自排好序。
///
/// 扩展名筛选面板按它分组显示：图片一类下是 jpg / png / webp……

@ProviderFor(extensionGroups)
final extensionGroupsProvider = ExtensionGroupsProvider._();

/// 每种类型下出现过的扩展名，各自排好序。
///
/// 扩展名筛选面板按它分组显示：图片一类下是 jpg / png / webp……

final class ExtensionGroupsProvider
    extends
        $FunctionalProvider<
          Map<FileType, List<String>>,
          Map<FileType, List<String>>,
          Map<FileType, List<String>>
        >
    with $Provider<Map<FileType, List<String>>> {
  /// 每种类型下出现过的扩展名，各自排好序。
  ///
  /// 扩展名筛选面板按它分组显示：图片一类下是 jpg / png / webp……
  ExtensionGroupsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'extensionGroupsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$extensionGroupsHash();

  @$internal
  @override
  $ProviderElement<Map<FileType, List<String>>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Map<FileType, List<String>> create(Ref ref) {
    return extensionGroups(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<FileType, List<String>> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<FileType, List<String>>>(value),
    );
  }
}

String _$extensionGroupsHash() => r'8e7984e4ea5ddfa930a72763f2d0dc3f65e1c6de';

/// 列表里出现过的文件夹，按第一次出现的先后。

@ProviderFor(folderList)
final folderListProvider = FolderListProvider._();

/// 列表里出现过的文件夹，按第一次出现的先后。

final class FolderListProvider
    extends $FunctionalProvider<List<String>, List<String>, List<String>>
    with $Provider<List<String>> {
  /// 列表里出现过的文件夹，按第一次出现的先后。
  FolderListProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'folderListProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$folderListHash();

  @$internal
  @override
  $ProviderElement<List<String>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  List<String> create(Ref ref) {
    return folderList(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<String>>(value),
    );
  }
}

String _$folderListHash() => r'bc02900e7ee37faa06c3464898f830675dbc9112';

/// 暂存区：从列表里「拿出来先放一边」的文件。
///
/// 只存 [FileInfo] 本身，顺序就是它们在原列表里的先后。取出时按这份顺序
/// 整块插回列表，所以连续暂存几批、再一次取出，看到的仍是原来的相对顺序。

@ProviderFor(StashList)
final stashListProvider = StashListProvider._();

/// 暂存区：从列表里「拿出来先放一边」的文件。
///
/// 只存 [FileInfo] 本身，顺序就是它们在原列表里的先后。取出时按这份顺序
/// 整块插回列表，所以连续暂存几批、再一次取出，看到的仍是原来的相对顺序。
final class StashListProvider
    extends $NotifierProvider<StashList, List<FileInfo>> {
  /// 暂存区：从列表里「拿出来先放一边」的文件。
  ///
  /// 只存 [FileInfo] 本身，顺序就是它们在原列表里的先后。取出时按这份顺序
  /// 整块插回列表，所以连续暂存几批、再一次取出，看到的仍是原来的相对顺序。
  StashListProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'stashListProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$stashListHash();

  @$internal
  @override
  StashList create() => StashList();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<FileInfo> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<FileInfo>>(value),
    );
  }
}

String _$stashListHash() => r'69fa7b291efad005d55130459ba2a6027c6c9a0b';

/// 暂存区：从列表里「拿出来先放一边」的文件。
///
/// 只存 [FileInfo] 本身，顺序就是它们在原列表里的先后。取出时按这份顺序
/// 整块插回列表，所以连续暂存几批、再一次取出，看到的仍是原来的相对顺序。

abstract class _$StashList extends $Notifier<List<FileInfo>> {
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
