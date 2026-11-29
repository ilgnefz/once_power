import 'dart:io';

/// 让用户选一个文件夹，取消时返回 null。
///
/// 用系统自带的目录选择框，不引第三方包：`file_selector` 和 `desktop_drop`
/// 对 `cross_file` 的版本要求冲突（装不上），`file_picker` 目前也没有接进来。
/// 三个平台各一条命令，够用且不会再牵扯依赖版本。
///
/// Windows 走 PowerShell 的 `FolderBrowserDialog`（Windows PowerShell 5.1 默认
/// 就是 STA，可以直接弹窗）；macOS 用 `osascript` 的 `choose folder`；Linux 用
/// `zenity`，没装就返回 null。
Future<String?> pickFolder() async {
  try {
    if (Platform.isWindows) return await _pickOnWindows();
    if (Platform.isMacOS) return await _pickOnMacos();
    return await _pickOnLinux();
  } catch (_) {
    // 弹不出来（没有 PowerShell / zenity、被策略拦掉）就当用户取消了，
    // 让调用方保持原来的值就好。
    return null;
  }
}

const String _windowsScript = r'''
Add-Type -AssemblyName System.Windows.Forms
$dialog = New-Object System.Windows.Forms.FolderBrowserDialog
$dialog.ShowNewFolderButton = $true
if ($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
  Write-Output $dialog.SelectedPath
}
''';

Future<String?> _pickOnWindows() async {
  final ProcessResult result = await Process.run('powershell', <String>[
    '-NoProfile',
    '-STA',
    '-Command',
    _windowsScript,
  ]);
  return _firstLine(result.stdout);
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
  final ProcessResult result = await Process.run('zenity', <String>[
    '--file-selection',
    '--directory',
  ]);
  return _firstLine(result.stdout);
}

String? _firstLine(Object? stdout) {
  final String text = '$stdout'.trim();
  if (text.isEmpty) return null;
  return text.split(RegExp(r'\r?\n')).first.trim();
}
