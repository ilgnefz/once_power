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

/// 日期分类用的「日期类型」（创建 / 修改 / 访问 / 拍摄）。

@ProviderFor(OrganizeDateType)
final organizeDateTypeProvider = OrganizeDateTypeProvider._();

/// 日期分类用的「日期类型」（创建 / 修改 / 访问 / 拍摄）。
final class OrganizeDateTypeProvider
    extends $NotifierProvider<OrganizeDateType, DateType> {
  /// 日期分类用的「日期类型」（创建 / 修改 / 访问 / 拍摄）。
  OrganizeDateTypeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'organizeDateTypeProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$organizeDateTypeHash();

  @$internal
  @override
  OrganizeDateType create() => OrganizeDateType();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateType value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateType>(value),
    );
  }
}

String _$organizeDateTypeHash() => r'020966583525e910484e8335fdebe8cff550d323';

/// 日期分类用的「日期类型」（创建 / 修改 / 访问 / 拍摄）。

abstract class _$OrganizeDateType extends $Notifier<DateType> {
  DateType build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<DateType, DateType>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DateType, DateType>,
              DateType,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// 日期分类的粒度：年月日 / 年月 / 年 / 月。

@ProviderFor(OrganizeDateShape)
final organizeDateShapeProvider = OrganizeDateShapeProvider._();

/// 日期分类的粒度：年月日 / 年月 / 年 / 月。
final class OrganizeDateShapeProvider
    extends $NotifierProvider<OrganizeDateShape, OrganizeDate> {
  /// 日期分类的粒度：年月日 / 年月 / 年 / 月。
  OrganizeDateShapeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'organizeDateShapeProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$organizeDateShapeHash();

  @$internal
  @override
  OrganizeDateShape create() => OrganizeDateShape();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OrganizeDate value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OrganizeDate>(value),
    );
  }
}

String _$organizeDateShapeHash() => r'83d8bba4ecab2159177ec6112e5169d63e3eba3a';

/// 日期分类的粒度：年月日 / 年月 / 年 / 月。

abstract class _$OrganizeDateShape extends $Notifier<OrganizeDate> {
  OrganizeDate build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<OrganizeDate, OrganizeDate>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<OrganizeDate, OrganizeDate>,
              OrganizeDate,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// 日期分类的分隔符（无 / 年月日 / 空格 / - / _）。

@ProviderFor(OrganizeDateSeparator)
final organizeDateSeparatorProvider = OrganizeDateSeparatorProvider._();

/// 日期分类的分隔符（无 / 年月日 / 空格 / - / _）。
final class OrganizeDateSeparatorProvider
    extends $NotifierProvider<OrganizeDateSeparator, OrganizeDateSeparate> {
  /// 日期分类的分隔符（无 / 年月日 / 空格 / - / _）。
  OrganizeDateSeparatorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'organizeDateSeparatorProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$organizeDateSeparatorHash();

  @$internal
  @override
  OrganizeDateSeparator create() => OrganizeDateSeparator();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OrganizeDateSeparate value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OrganizeDateSeparate>(value),
    );
  }
}

String _$organizeDateSeparatorHash() =>
    r'0f748f0dfab5a68ad215e4c4149d88b1dd2f4525';

/// 日期分类的分隔符（无 / 年月日 / 空格 / - / _）。

abstract class _$OrganizeDateSeparator extends $Notifier<OrganizeDateSeparate> {
  OrganizeDateSeparate build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<OrganizeDateSeparate, OrganizeDateSeparate>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<OrganizeDateSeparate, OrganizeDateSeparate>,
              OrganizeDateSeparate,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// 整理模式「文件 → 目标文件夹」的预览映射，由 `updateNameBy` 的 organize
/// 分支整表写入。列表整理页用它显示即将搬到的文件夹；空串 / 不存在的 id
/// 表示这条文件不搬（保持原文件夹）。

@ProviderFor(OrganizePreview)
final organizePreviewProvider = OrganizePreviewProvider._();

/// 整理模式「文件 → 目标文件夹」的预览映射，由 `updateNameBy` 的 organize
/// 分支整表写入。列表整理页用它显示即将搬到的文件夹；空串 / 不存在的 id
/// 表示这条文件不搬（保持原文件夹）。
final class OrganizePreviewProvider
    extends $NotifierProvider<OrganizePreview, Map<String, String>> {
  /// 整理模式「文件 → 目标文件夹」的预览映射，由 `updateNameBy` 的 organize
  /// 分支整表写入。列表整理页用它显示即将搬到的文件夹；空串 / 不存在的 id
  /// 表示这条文件不搬（保持原文件夹）。
  OrganizePreviewProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'organizePreviewProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$organizePreviewHash();

  @$internal
  @override
  OrganizePreview create() => OrganizePreview();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, String>>(value),
    );
  }
}

String _$organizePreviewHash() => r'7d117521355128c54d224bf87dd7b2eff49836e0';

/// 整理模式「文件 → 目标文件夹」的预览映射，由 `updateNameBy` 的 organize
/// 分支整表写入。列表整理页用它显示即将搬到的文件夹；空串 / 不存在的 id
/// 表示这条文件不搬（保持原文件夹）。

abstract class _$OrganizePreview extends $Notifier<Map<String, String>> {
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
