import 'dart:async';
import 'dart:io';

import 'package:once_power/constant/key.dart';
import 'package:once_power/core/app_dir.dart';
import 'package:once_power/service/storage.dart';
import 'package:path/path.dart' as p;

/// 会被统计的三类操作，对应设置页上的三个数字。
enum StatAction { rename, organize, date }

/// 使用统计：一共处理过多少个文件、各操作改了多少个。
///
/// 只在真正落地之后累加 —— 按下「应用」但一个文件都没变（目标全被跳过、日期
/// 本来就是这个值）时不会涨，数字才对得上用户看到的结果。
///
/// 「共处理文件」按**文件路径**去重：同一个路径只算一次，反复对同一批文件点
/// 应用不会翻倍。去重要记住处理过哪些路径，存在
/// `<软件目录>/stats/handled.txt` 里（一行一个，小写 + 正斜杠归一）；不塞进
/// 设置项是因为那样每次累加都要重写整份清单。
class AppStats {
  AppStats._();

  /// 共处理文件数（按路径去重）。
  static int get files => StorageService.getInt(AppKeys.statFiles) ?? 0;

  /// 某一类操作一共处理了多少个文件（不去重，同一条改两次就是两个）。
  static int count(StatAction action) =>
      StorageService.getInt(_key(action)) ?? 0;

  /// 记一次成功落地的操作。传的是文件**处理前**的路径。
  ///
  /// 调用方不必 await：计数先同步写进设置的内存缓存（页面立刻能读到新值），
  /// 去重清单和落盘在后台补完。
  static Future<void> record(StatAction action, Iterable<String> paths) async {
    final List<String> list = <String>[
      for (final String path in paths)
        if (path.isNotEmpty) _normalize(path),
    ];
    if (list.isEmpty) return;

    // 操作数每次都加：同一个文件改两次名就是两次操作。
    unawaited(StorageService.setInt(_key(action), count(action) + list.length));

    final Set<String> handled = await (_handled ??= _load());
    final List<String> fresh = <String>[
      for (final String path in list)
        if (handled.add(path)) path,
    ];
    if (fresh.isEmpty) return;
    unawaited(StorageService.setInt(AppKeys.statFiles, files + fresh.length));
    await _append(fresh);
  }

  static String _key(StatAction action) => switch (action) {
    StatAction.rename => AppKeys.statRename,
    StatAction.organize => AppKeys.statOrganize,
    StatAction.date => AppKeys.statDate,
  };

  /// Windows 的路径大小写不敏感，分隔符也可能混着写，统一之后再比。
  static String _normalize(String path) =>
      path.replaceAll(r'\', '/').toLowerCase();

  // ── 去重清单 ────────────────────────────────────────────────────────────

  static const String _dirName = 'stats';
  static const String _fileName = 'handled.txt';

  /// 清单只读一次；写不进去时退化成「只在这次运行里去重」，数字照常累加。
  static Future<Set<String>>? _handled;
  static Directory? _directory;
  static bool _probed = false;

  static Directory? _dir() {
    if (_probed) return _directory;
    _probed = true;
    return _directory =
        debugDir ??
        writableAppDataDirectory(_dirName, probeName: '.once-power-stat-probe');
  }

  /// 测试用：把去重清单挪到临时目录，免得往 Flutter SDK 的 bin 里写东西。
  /// 传 null 回到正常路径，并清掉已经读进来的缓存。
  static void debugUse(Directory? dir) {
    debugDir = dir;
    _handled = null;
    _directory = null;
    _probed = false;
  }

  static Directory? debugDir;

  static Future<Set<String>> _load() async {
    final Set<String> set = <String>{};
    final Directory? dir = _dir();
    if (dir == null) return set;
    try {
      final File file = File(p.join(dir.path, _fileName));
      if (!file.existsSync()) return set;
      for (final String line in await file.readAsLines()) {
        if (line.isNotEmpty) set.add(line);
      }
    } catch (_) {
      // 清单读不出来只影响去重，统计数字本身没错。
    }
    return set;
  }

  static Future<void> _append(List<String> paths) async {
    final Directory? dir = _dir();
    if (dir == null) return;
    try {
      await File(p.join(dir.path, _fileName))
          .writeAsString('${paths.join('\n')}\n', mode: FileMode.append);
    } catch (_) {
      // 写不进去下次就重复计入，不值得打断重命名 / 整理。
    }
  }
}
