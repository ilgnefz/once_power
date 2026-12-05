import 'dart:async';

import 'package:once_power/constant/key.dart';
import 'package:once_power/enmu/date.dart';
import 'package:once_power/enmu/organize.dart';
import 'package:once_power/service/storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'organize.g.dart';

/// 日期分类里可选的日期类型，和下拉里的顺序一致。
///
/// 存档存的是这个列表的下标，所以顺序不能随便改（加项只能往后加）。
const List<DateType> organizeDateTypes = <DateType>[
  DateType.created,
  DateType.modified,
  DateType.accessed,
  DateType.exif,
];

/// 读存档里的下标；越界 / 没存过都落回第一项，不然一进页面就 RangeError。
T _pickAt<T>(List<T> values, int? index) =>
    values[index != null && index >= 0 && index < values.length ? index : 0];

/// 普通模式的目标文件夹。输入框、选文件夹按钮和 `organize()` 共用一份。
@riverpod
class TargetFolder extends _$TargetFolder {
  @override
  String build() => StorageService.getString(AppKeys.targetFolder) ?? '';

  void update(String value) {
    state = value;
    unawaited(StorageService.setString(AppKeys.targetFolder, value));
  }
}

/// 组名 → 目标文件夹。
///
/// 整理时按文件自己的组名去这张表里查；组名在文件上、文件夹在表里，所以
/// 改了映射不用重新给文件设组。
@riverpod
class GroupFolders extends _$GroupFolders {
  @override
  Map<String, String> build() =>
      StorageService.getStringMap(AppKeys.groupFolder);

  /// 整表写入（弹窗点保存时用）：没填的组直接丢掉，省得存一堆空串。
  void save(Map<String, String> value) {
    final Map<String, String> next = <String, String>{
      for (final MapEntry<String, String> entry in value.entries)
        if (entry.value.isNotEmpty) entry.key: entry.value,
    };
    state = next;
    unawaited(StorageService.setStringMap(AppKeys.groupFolder, next));
  }
}

/// 文件类型（[key] 存 `FileType.name`）→ 目标文件夹。
@riverpod
class TypeFolders extends _$TypeFolders {
  @override
  Map<String, String> build() =>
      StorageService.getStringMap(AppKeys.typeFolder);

  void save(Map<String, String> value) {
    final Map<String, String> next = <String, String>{
      for (final MapEntry<String, String> entry in value.entries)
        if (entry.value.isNotEmpty) entry.key: entry.value,
    };
    state = next;
    unawaited(StorageService.setStringMap(AppKeys.typeFolder, next));
  }
}

/// 日期分类用的「日期类型」（创建 / 修改 / 访问 / 拍摄）。
@riverpod
class OrganizeDateType extends _$OrganizeDateType {
  @override
  DateType build() => _pickAt(
    organizeDateTypes,
    StorageService.getInt(AppKeys.organizeDateType),
  );

  void update(DateType value) {
    state = value;
    unawaited(
      StorageService.setInt(
        AppKeys.organizeDateType,
        organizeDateTypes.indexOf(value),
      ),
    );
  }
}

/// 日期分类的粒度：年月日 / 年月 / 年 / 月。
@riverpod
class OrganizeDateShape extends _$OrganizeDateShape {
  @override
  OrganizeDate build() =>
      _pickAt(OrganizeDate.values, StorageService.getInt(AppKeys.organizeDate));

  void update(OrganizeDate value) {
    state = value;
    unawaited(
      StorageService.setInt(
        AppKeys.organizeDate,
        OrganizeDate.values.indexOf(value),
      ),
    );
  }
}

/// 日期分类的分隔符（无 / 年月日 / 空格 / - / _）。
@riverpod
class OrganizeDateSeparator extends _$OrganizeDateSeparator {
  @override
  OrganizeDateSeparate build() => _pickAt(
    OrganizeDateSeparate.values,
    StorageService.getInt(AppKeys.organizeDateSeparate),
  );

  void update(OrganizeDateSeparate value) {
    state = value;
    unawaited(
      StorageService.setInt(
        AppKeys.organizeDateSeparate,
        OrganizeDateSeparate.values.indexOf(value),
      ),
    );
  }
}

/// 整理模式「文件 → 目标文件夹」的预览映射，由 `updateNameBy` 的 organize
/// 分支整表写入。列表整理页用它显示即将搬到的文件夹；空串 / 不存在的 id
/// 表示这条文件不搬（保持原文件夹）。
@riverpod
class OrganizePreview extends _$OrganizePreview {
  @override
  Map<String, String> build() => const <String, String>{};

  void replace(Map<String, String> value) => state = value;
}
