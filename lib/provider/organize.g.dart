// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'organize.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 普通模式的目标文件夹。输入框、选文件夹按钮和 `organize()` 共用一份。

@ProviderFor(TargetFolder)
final targetFolderProvider = TargetFolderProvider._();

/// 普通模式的目标文件夹。输入框、选文件夹按钮和 `organize()` 共用一份。
final class TargetFolderProvider
    extends $NotifierProvider<TargetFolder, String> {
  /// 普通模式的目标文件夹。输入框、选文件夹按钮和 `organize()` 共用一份。
  TargetFolderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'targetFolderProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$targetFolderHash();

  @$internal
  @override
  TargetFolder create() => TargetFolder();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$targetFolderHash() => r'dc787657e6d9b8a444939e786f38d0c670e81ec2';

/// 普通模式的目标文件夹。输入框、选文件夹按钮和 `organize()` 共用一份。

abstract class _$TargetFolder extends $Notifier<String> {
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

/// 组名 → 目标文件夹。
///
/// 整理时按文件自己的组名去这张表里查；组名在文件上、文件夹在表里，所以
/// 改了映射不用重新给文件设组。

@ProviderFor(GroupFolders)
final groupFoldersProvider = GroupFoldersProvider._();

/// 组名 → 目标文件夹。
///
/// 整理时按文件自己的组名去这张表里查；组名在文件上、文件夹在表里，所以
/// 改了映射不用重新给文件设组。
final class GroupFoldersProvider
    extends $NotifierProvider<GroupFolders, Map<String, String>> {
  /// 组名 → 目标文件夹。
  ///
  /// 整理时按文件自己的组名去这张表里查；组名在文件上、文件夹在表里，所以
  /// 改了映射不用重新给文件设组。
  GroupFoldersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'groupFoldersProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$groupFoldersHash();

  @$internal
  @override
  GroupFolders create() => GroupFolders();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, String>>(value),
    );
  }
}

String _$groupFoldersHash() => r'6f5ac653a1cdd4654155b73b7aee0255b0911621';

/// 组名 → 目标文件夹。
///
/// 整理时按文件自己的组名去这张表里查；组名在文件上、文件夹在表里，所以
/// 改了映射不用重新给文件设组。

abstract class _$GroupFolders extends $Notifier<Map<String, String>> {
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

/// 文件类型（[key] 存 `FileType.name`）→ 目标文件夹。

@ProviderFor(TypeFolders)
final typeFoldersProvider = TypeFoldersProvider._();

/// 文件类型（[key] 存 `FileType.name`）→ 目标文件夹。
final class TypeFoldersProvider
    extends $NotifierProvider<TypeFolders, Map<String, String>> {
  /// 文件类型（[key] 存 `FileType.name`）→ 目标文件夹。
  TypeFoldersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'typeFoldersProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$typeFoldersHash();

  @$internal
  @override
  TypeFolders create() => TypeFolders();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, String>>(value),
    );
  }
}

String _$typeFoldersHash() => r'b29fb18ae49998033e1e6862e87eb7f6a8c9e144';

/// 文件类型（[key] 存 `FileType.name`）→ 目标文件夹。

abstract class _$TypeFolders extends $Notifier<Map<String, String>> {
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
