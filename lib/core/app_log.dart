import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:once_power/core/log.dart' show logDirectories;
import 'package:once_power/src/rust/api/log.dart' as rust;
import 'package:path/path.dart' as p;

/// 诊断日志的门面。视图 / provider / core 里只 import 这个文件，不直接碰生成
/// 的 `src/rust/api/log.dart`。
///
/// 真正写文件的是 Rust（`rust/src/api/log.rs`：目录选择、按天滚动、保留 30 天、
/// panic 钩子都在那边）。这里只做三件 Rust 做不了的事：
///
/// - **Rust 起来之前先兜住**：`RustLib.init()` 之前（插件初始化、本地化加载、
///   窗口创建）抛的错，先放进内存，[attach] 之后补写；
/// - **测试可替换**：单元测试不该为了写一条日志去加载原生库，[useSinkForTest]
///   换成内存实现；
/// - **永不抛异常**：日志写失败只是丢一条日志，绝不能因为它把业务打断。
///
/// 另有一件：正常退出时 [finish] 会把「这次运行没出过事」的日志删掉，
/// 所以打开日志目录看到的文件，基本都是真出过问题的。
///
/// 注意这里**不是**操作流水（`core/log.dart` 那种可恢复的旧路径 → 新路径），
/// 两者只在文件名前缀上区分（`diag-*` / `log_r*`），不要混用。
class AppLog {
  AppLog._();

  /// 测试用的替身；为 null 时走 Rust。
  static void Function(rust.LogLevel level, String message)? _sink;

  /// Rust 就绪之前攒下的日志。上限 100 条：启动阶段刷屏说明别处有 bug，
  /// 留最近的够定位，不该无限涨。
  static final List<({rust.LogLevel level, String message})> _pending =
      <({rust.LogLevel level, String message})>[];

  static bool _attached = false;

  /// 这次运行有没有记过警告 / 错误。退出时据此决定日志留不留。
  ///
  /// 只管 AppLog 这一路的写入；Rust 自己写的错误（比如缩略图生成失败）不经过
  /// 这里，[finish] 还会翻一遍文件内容兜底。
  static bool _hasIssue = false;

  /// 这次运行开始的时间。[finish] 只碰这之后写过的文件，历史日志不动。
  static DateTime _startedAt = DateTime.now();

  /// Rust 初始化完之后调用一次（见 `config/app.dart`）。
  static void attach() {
    if (_attached) return;
    _attached = true;
    _startedAt = DateTime.now();
    if (_pending.isEmpty) return;
    final List<({rust.LogLevel level, String message})> queued =
        <({rust.LogLevel level, String message})>[..._pending];
    _pending.clear();
    for (final ({rust.LogLevel level, String message}) entry in queued) {
      _write(entry.level, entry.message);
    }
  }

  /// 测试里换成内存 sink；传 null 恢复成写 Rust。
  @visibleForTesting
  static void useSinkForTest(
    void Function(rust.LogLevel level, String message)? sink,
  ) {
    _sink = sink;
  }

  static void debug(String message) => _write(rust.LogLevel.debug, message);

  static void info(String message) => _write(rust.LogLevel.info, message);

  static void warning(String message) => _write(rust.LogLevel.warning, message);

  /// [error] 可以是异常对象，[stack] 一般传 `StackTrace.current` 或
  /// `FlutterErrorDetails.stack`；Rust 侧会把续行缩进，看起来还是一条。
  static void error(Object error, [StackTrace? stack]) {
    _write(rust.LogLevel.error, stack == null ? '$error' : '$error\n$stack');
  }

  /// 正常退出时调用（见 `core/window.dart`）：这次运行没出过事，就把这次写下的
  /// 诊断日志删掉。
  ///
  /// 「出过事」有两条判据，任一条成立就整批保留：
  /// - 本次运行调过 [warning] / [error]；
  /// - 这次运行碰过的日志文件里已经有 `[WARNING]` / `[ERROR]` —— Rust 侧自己
  ///   写的错误（缩略图、GPS 解析那些）不经过这个门面，只能从文件内容上看。
  ///
  /// 崩溃、断电、任务管理器结束进程都走不到这里，所以真出事那份一定留着；
  /// 只有「一切正常 + 正常关闭」才删。
  static Future<void> finish() async {
    if (!_attached || _sink != null || _hasIssue) return;
    // 用「已存在的目录」而不是 logDirectory()：后者为了拿可写位置会顺手建目录，
    // 干净启动干净退出的时候不该在盘上凭空多出一个空的 logs 文件夹。
    // 两处（exe 旁 / LOCALAPPDATA）都扫，迁移过安装位置的情况也盖得住。
    try {
      for (final Directory dir in logDirectories()) {
        await deleteCleanSessionLogs(dir, _startedAt);
      }
    } catch (_) {
      // 清日志失败绝不能拖住退出。
    }
  }

  static void _write(rust.LogLevel level, String message) {
    if (level == rust.LogLevel.warning || level == rust.LogLevel.error) {
      _hasIssue = true;
    }
    final void Function(rust.LogLevel level, String message)? sink = _sink;
    if (sink != null) {
      sink(level, message);
      return;
    }
    if (!_attached) {
      if (_pending.length < 100) {
        _pending.add((level: level, message: message));
      }
      return;
    }
    try {
      rust.appendLog(level: level, message: message);
    } catch (_) {
      // 库没加载成功 / 桥接坏了：日志丢了就算了，别让调用方跟着崩。
    }
  }
}

/// 删掉 [dir] 里自 [since] 之后写过的诊断日志，返回删掉了几个。
///
/// 只要其中一份里有 `[WARNING]` / `[ERROR]` 就整批不动：一次运行跨了午夜会
/// 碰到两天的文件，留一半会让日志缺前半段。删不掉（被占用）的跳过，不值得为
/// 它卡住退出。
///
/// 单独拿出来是为了能直接对着临时目录测，不必真的跑一遍 App。
@visibleForTesting
Future<int> deleteCleanSessionLogs(Directory dir, DateTime since) async {
  final List<File> files = _sessionFiles(dir, since);
  if (files.isEmpty) return 0;
  for (final File file in files) {
    if (await _containsIssue(file)) return 0;
  }
  int deleted = 0;
  for (final File file in files) {
    try {
      file.deleteSync();
      deleted++;
    } catch (_) {}
  }
  return deleted;
}

/// 这次运行写过的诊断日志。
///
/// 用修改时间判断，而不是从文件名里解析日期：跨午夜、单文件写满换号
/// （`diag-20261204-2.log`）都不用特殊处理，历史日志也不会被误删。
/// 留 2 秒余量，免得启动瞬间 Rust 刚写下的那几行因为时间戳精度被漏掉。
List<File> _sessionFiles(Directory dir, DateTime since) {
  final DateTime after = since.subtract(const Duration(seconds: 2));
  final List<File> files = <File>[];
  try {
    for (final FileSystemEntity entity in dir.listSync()) {
      if (entity is! File) continue;
      final String name = p.basename(entity.path);
      if (!name.startsWith('diag-') && !name.startsWith('err-')) continue;
      if (entity.lastModifiedSync().isBefore(after)) continue;
      files.add(entity);
    }
  } catch (_) {
    // 目录读不了就当没有：宁可一份日志留着，别把退出流程搞崩。
    return <File>[];
  }
  return files;
}

/// 文件里有没有警告 / 错误。读不了（占用、不是文本）也算有：
/// 宁可多留一份日志，也不要因为一次解析失败把线索删了。
Future<bool> _containsIssue(File file) async {
  try {
    final Stream<String> lines = file
        .openRead()
        .transform(utf8.decoder)
        .transform(const LineSplitter());
    await for (final String line in lines) {
      // 只看行首的级别标记：正文里恰好出现 "[ERROR]" 不算。
      if (_issueTag.hasMatch(line)) return true;
    }
  } catch (_) {
    return true;
  }
  return false;
}

/// `[2026-12-04 15:25:39.091] [ERROR] …`，续行有缩进、不会以 `[` 开头。
final RegExp _issueTag = RegExp(r'^\[[^\]]*\] \[(WARNING|ERROR)\]');
