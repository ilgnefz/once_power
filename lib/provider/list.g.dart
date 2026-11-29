// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'list.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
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
