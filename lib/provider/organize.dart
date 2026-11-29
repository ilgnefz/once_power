import 'dart:async';

import 'package:once_power/constant/key.dart';
import 'package:once_power/service/storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'organize.g.dart';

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
