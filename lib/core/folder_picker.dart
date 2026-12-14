import 'dart:io';

import 'package:once_power/src/rust/api/dialog.dart' as rust_dialog;

/// 让用户选一个文件夹，取消时返回 null。
///
/// `file_picker` 被上游 `cross_file` 的版本冲突卡住装不上，暂时用 Rust 侧
/// 的 rfd 顶上（见 `rust/src/api/dialog.rs`），等 file_picker 更新后换回去。
///
/// Windows 走 rfd 的 `IFileOpenDialog`，和资源管理器同款对话框、支持新建
/// 文件夹，也不用再为一次选目录起一个 PowerShell 进程；macOS 用 `osascript`
/// 的 `choose folder`；Linux 用 `zenity`，没装就返回 null。
Future<String?> pickFolder() async {
  try {
    if (Platform.isWindows) return await rust_dialog.pickFolder();
    if (Platform.isMacOS) return await _pickOnMacos();
    return await _pickOnLinux();
  } catch (_) {
    // 弹不出来（没有 zenity / 被策略拦掉）就当用户取消了，
    // 让调用方保持原来的值就好。
    return null;
  }
}

Future<String?> _pickOnMacos() async {
  final ProcessResult result = await Process.run('osascript', <String>[
    '-e',
    'POSIX path of (choose folder)',
  ]);
  // choose folder 返回的路径结尾带一个分隔符，去掉才和手输 / 拖入的路径一致。
  final String? path = _firstLine(result.stdout);
  if (path == null) return null;
  return path.endsWith('/') ? path.substring(0, path.length - 1) : path;
}

Future<String?> _pickOnLinux() async {
  // GNOME 系自带 zenity，KDE 系默认只有 kdialog：先试 zenity，命令不存在
  // 时抛 ProcessException 再换 kdialog。取消时 zenity 退出码非 0 且没有
  // 输出，这里当作取消，不能接着弹第二个框。
  for (final (String bin, List<String> args) in <(String, List<String>)>[
    ('zenity', <String>['--file-selection', '--directory']),
    ('kdialog', <String>['--getexistingdirectory', '.']),
  ]) {
    try {
      final ProcessResult result = await Process.run(bin, args);
      return _firstLine(result.stdout);
    } on ProcessException {
      continue;
    }
  }
  return null;
}

String? _firstLine(Object? stdout) {
  final String text = '$stdout'.trim();
  if (text.isEmpty) return null;
  return text.split(RegExp(r'\r?\n')).first.trim();
}
