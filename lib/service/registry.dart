import 'dart:io';

import 'package:once_power/constant/text.dart';
import 'package:win32_registry/win32_registry.dart';

/// Windows 文件资源管理器的右键菜单，写在 HKCU 下，不需要管理员权限。
///
/// 免安装版没有安装器代写注册表，所以由程序自己注册 / 反注册，开关是
/// `AppKeys.contextMenu`。三处入口对齐旧版：文件、文件夹、文件夹空白处。
///
/// 多选能一次读进来的关键是 `MultiSelectModel=Player`：
/// - 不写时按 `Document` 处理，每个文件启动一次进程，上限 15 个；
/// - `Player` 是 Explorer 只启动一次，把所有选中的路径作为命令行参数传入
///   （legacy verb 上限 100 个）。
///
/// 关键细节：`%1` 展开出来的是**裸路径**，Explorer 不保证补引号 —— 带空格的
/// 单个路径会被命令行拆成几段，收到之后由 `core/upload.dart` 的
/// `openPathsFromArgs` 按空格拼回去。所以 command 里也不能给 `%1` 套引号：
/// 多选时那会变成一个大引号包住的整串。单个 `%V` 没这个问题，必须自己加引号。
class AppRegistry {
  const AppRegistry._();

  /// 注册表键名：改动会让旧键变成孤儿，所以固定用应用名。
  static const String _name = AppText.appName;

  static const String _fileKey = r'Software\Classes\*\shell\' + _name;
  static const String _folderKey = r'Software\Classes\Directory\shell\' + _name;
  static const String _backgroundKey =
      r'Software\Classes\Directory\Background\shell\' + _name;

  static String get _exe => Platform.resolvedExecutable;

  /// [title] 是菜单上显示的文字，由调用方按当前语言传入。
  static void register({required String title}) {
    if (!Platform.isWindows) return;
    _write(_fileKey, '%1', title: title, player: true);
    _write(_folderKey, '%1', title: title, player: true);
    _write(_backgroundKey, '%V', title: title);
  }

  static void unregister() {
    if (!Platform.isWindows) return;
    for (final String key in <String>[_fileKey, _folderKey, _backgroundKey]) {
      try {
        CURRENT_USER.removeSubkey(key);
      } catch (_) {
        // 菜单本来就没注册过 / 用户手工删了：反注册做不到幂等，忽略即可。
      }
    }
  }

  static void _write(
    String key,
    String arg, {
    required String title,
    bool player = false,
  }) {
    final RegistryKey menu = CURRENT_USER.create(key);
    try {
      menu.setValue('', RegistryValue.string(title));
      menu.setValue('Icon', RegistryValue.string(_exe));
      if (player) {
        menu.setValue('MultiSelectModel', RegistryValue.string('Player'));
      }
      final RegistryKey command = menu.create('command');
      try {
        // REG_SZ：路径是绝对路径，不需要环境变量展开；用 REG_EXPAND_SZ 反而
        // 可能让 explorer 把 %1 当成环境变量。%1 / %V 由 Shell 自己替换。
        //
        // 引号只加在 exe 和「裸占位符」（%V）上；`%1` 展开出来是裸路径，
        // 套引号反而会把多选整串包在一起，带空格的情况由 Dart 侧拼回去。
        final String placeholder = player ? arg : '"$arg"';
        command.setValue('', RegistryValue.string('"$_exe" $placeholder'));
      } finally {
        command.close();
      }
    } finally {
      menu.close();
    }
  }
}
