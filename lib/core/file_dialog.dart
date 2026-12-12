import 'dart:io';

import 'package:once_power/src/rust/api/dialog.dart' as rust_dialog;

/// 让用户选一个文件，取消时返回 null。
///
/// `file_picker` 被上游 `cross_file` 的版本冲突卡住装不上，暂时用 Rust 侧的
/// rfd 顶上（见 `rust/src/api/dialog.rs`），等 file_picker 更新后换回去。
/// 目前只有 Windows 有实现，其他平台返回 null。
///
/// [extensions] 是允许的后缀（不带点），空表示不限格式。
Future<String?> pickFile({List<String> extensions = const <String>[]}) async {
  if (!Platform.isWindows) return null;
  return rust_dialog.pickFile(extensions: extensions);
}

/// 让用户选多个文件（不限格式），取消时返回空列表。
Future<List<String>> pickFiles() async {
  if (!Platform.isWindows) return const <String>[];
  return rust_dialog.pickFiles();
}

/// 另存为：让用户选保存路径，取消时返回 null。
///
/// [defaultName] 预填文件名，[extensions] 是后缀过滤（不带点）。
Future<String?> saveFile({
  required String defaultName,
  List<String> extensions = const <String>[],
}) async {
  if (!Platform.isWindows) return null;
  return rust_dialog.saveFile(defaultName: defaultName, extensions: extensions);
}
