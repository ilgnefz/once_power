import 'dart:convert';
import 'dart:io';

import 'package:once_power/core/app_dir.dart';
import 'package:once_power/core/file_move.dart';
import 'package:path/path.dart' as p;

/// 操作流水：可恢复的「旧路径 → 新路径」，**不是**诊断日志。
///
/// 诊断日志（异常 / 警告 / 崩溃栈）由 Rust 写，见 `rust/src/api/log.rs` 与
/// Dart 侧的 `core/app_log.dart`。两者落在同一个 `logs` 目录里，靠前缀区分：
/// `log_r*.log` / `log_o*.log` 是这里的操作记录，`diag-*.log` 是那边的诊断输出。
/// [loadRenameLogs] 只认 `log_` 前缀，不会把诊断日志列进恢复列表。

/// 一次操作的类型：重命名和整理写的是同一种「旧路径 → 新路径」，恢复也走同一套
/// 逻辑，所以列表只有一张表。
///
/// 类型不占表格的一列，而是并进文件名：`log_r2026…` 是重命名、`log_o2026…` 是
/// 整理。名称那一列本来就要显示日志名，多一个字母不花额外宽度，也不用为
/// 「类型 / 重命名 / 整理」这几个词各准备一份翻译。
enum RenameAction {
  rename('r'),
  organize('o');

  const RenameAction(this.tag);

  /// 文件名里代表类型的那一个字母。
  final String tag;

  static RenameAction fromTag(String? tag) => RenameAction.values.firstWhere(
    (RenameAction e) => e.tag == tag,
    orElse: () => RenameAction.rename,
  );
}

/// 一次操作（重命名 / 整理）留下的日志文件。
class RenameLog {
  const RenameLog({
    required this.path,
    required this.name,
    required this.time,
    required this.count,
    this.action = RenameAction.rename,
  });

  /// 日志文件的完整路径，删除和读取都靠它。
  final String path;

  /// 文件名，界面上显示成日志的「名称」。
  final String name;

  /// 创建时间。优先取文件名里的时间，解析不出来才看文件本身。
  final DateTime time;

  /// 这份日志记了多少个文件，也就是那次操作成功了多少个。
  final int count;

  /// 这次操作是重命名还是整理 —— 从文件名的 `r` / `o` 读出来。
  final RenameAction action;
}

/// 日志里的一行：改名前 → 改名后。
typedef RenameRecord = ({String from, String to});

/// 恢复的结果。分开计数是为了如实告诉用户哪些没恢复、为什么。
class RestoreResult {
  const RestoreResult({
    this.restored = const <String>[],
    this.missing = 0,
    this.conflict = 0,
    this.failed = 0,
    this.cancelled = false,
  });

  /// 恢复成功的旧路径，调用方可以直接拿去重新加进列表。
  final List<String> restored;

  /// 目标文件早就不在了（被删 / 被移走 / 又改了名）。
  final int missing;

  /// 原来的名字被别的文件占了，不能覆盖。
  final int conflict;

  /// 改名本身出错（占用中、没权限）。
  final int failed;

  /// 用户中途点了取消：已经搬回去的照算，剩下的留在原处。
  final bool cancelled;

  int get skipped => missing + conflict + failed;
}

/// 恢复过程中的进度回调。
///
/// `done / total` 是文件数（跨盘复制一个文件也可能几十秒）；`copied / size`
/// 是当前正在搬的那个文件的字节数，同盘 `rename` 时一直是 0，界面上据此决定
/// 要不要画进度条。
typedef RestoreProgress = void Function(
  int done,
  int total,
  int copied,
  int size,
);

/// 一行记录的格式，和旧版的日志文件保持一致：`旧路径 <=====> 新路径`。
///
/// 用纯文本而不是 JSON：这份日志是给人看的，出问题时用户能把文件直接发过来；
/// Windows 的文件名不允许出现 `<`，所以分隔符不可能和路径本身撞上。
const String _separator = ' <=====> ';

/// 日志名字里的时间：`log_r20261130194408.log`。
///
/// 类型那个字母是可选的：以前写的 `log_2026…` 没有它，按重命名处理。
final RegExp _nameTime = RegExp(
  r'^log_[a-z]?(\d{4})(\d{2})(\d{2})(\d{2})(\d{2})(\d{2})',
);

Directory? _resolved;

/// 写日志用的目录。
///
/// 优先软件目录下的 `logs`（绿色版就地就能看到）；装在 Program Files 里时
/// exe 目录通常不可写，这时退回 `%LOCALAPPDATA%\OncePower\logs`。两条路径
/// 都写不进去时返回 null，调用方按「这次不记」处理，不要为此打断重命名。
Directory? logDirectory() {
  final Directory? cached = _resolved;
  if (cached != null) return cached;
  return _resolved = writableAppDataDirectory(
    'logs',
    probeName: '.once-power-log-probe',
  );
}

/// 读日志时扫的目录：软件目录 + 本地数据目录。
///
/// 两个都读：用户可能既有绿色版的旧日志，又在新位置装了正式版，只扫一处会
/// 让另一批记录凭空消失。
List<Directory> logDirectories() => existingAppDataDirectories('logs');

/// 在系统文件管理器里打开日志目录，返回是否弹出成功。
///
/// 设置页只列得出「操作记录」；诊断日志（`diag-*.log`，由 Rust 写）和升级前
/// 留在另一个目录里的旧日志都在同一个文件夹里，用户得能自己去看。
/// 两个候选目录都写不进去时 [logDirectory] 返回 null，这里如实返回 false，
/// 由调用方提示，不要静默 —— 点了没反应比报错更让人困惑。
Future<bool> openLogDirectory() async {
  final Directory? dir = logDirectory();
  if (dir == null) return false;
  return openInFileManager(dir.path);
}

/// 日志名字里的类型字母：`log_r…` / `log_o…`，没有就是重命名。
final RegExp _nameAction = RegExp(r'^log_([a-z])?\d{14}');

/// 把一次操作的结果写成日志文件，返回文件路径。
///
/// 一条记录都没有（全部失败）时不建空文件 —— 空日志既不能恢复也没法看。
Future<String?> writeRenameLog(
  List<RenameRecord> items, {
  RenameAction action = RenameAction.rename,
}) async {
  if (items.isEmpty) return null;
  final Directory? dir = logDirectory();
  if (dir == null) return null;

  final DateTime now = DateTime.now();
  String name = 'log_${action.tag}${_stamp(now)}.log';
  // 同一秒内连着改两次会撞名：加序号，不覆盖上一份。
  for (int i = 1; File(p.join(dir.path, name)).existsSync(); i++) {
    name = 'log_${action.tag}${_stamp(now)}-$i.log';
  }

  final String content = items
      .map((RenameRecord e) => '${e.from}$_separator${e.to}')
      .join('\n');
  final File file = File(p.join(dir.path, name));
  try {
    await file.writeAsString(content, flush: true);
    return file.path;
  } catch (_) {
    return null;
  }
}

/// 列出所有日志，新的在前。
Future<List<RenameLog>> loadRenameLogs() async {
  final List<RenameLog> logs = <RenameLog>[];
  for (final Directory dir in logDirectories()) {
    final List<FileSystemEntity> entities;
    try {
      entities = await dir.list().toList();
    } catch (_) {
      continue;
    }
    for (final FileSystemEntity entity in entities) {
      if (entity is! File) continue;
      final String name = p.basename(entity.path);
      if (!name.startsWith('log_') || !name.endsWith('.log')) continue;
      final int count = await _countLines(entity);
      // 一行都没有的日志（旧版写了没内容的那些）列出来也没用。
      if (count == 0) continue;
      logs.add(
        RenameLog(
          path: entity.path,
          name: name,
          time: _timeOf(name, entity),
          count: count,
          action: RenameAction.fromTag(_nameAction.firstMatch(name)?.group(1)),
        ),
      );
    }
  }
  logs.sort((RenameLog a, RenameLog b) => b.time.compareTo(a.time));
  return logs;
}

/// 读一份日志里的全部记录。
Future<List<RenameRecord>> readRenameLog(String path) async {
  final File file = File(path);
  if (!await file.exists()) return const <RenameRecord>[];
  final String content;
  try {
    content = await file.readAsString();
  } catch (_) {
    return const <RenameRecord>[];
  }
  final List<RenameRecord> items = <RenameRecord>[];
  for (final String line in const LineSplitter().convert(content)) {
    // `#` 开头的行不是记录：旧日志可能带着手写的说明，跳过不影响恢复。
    if (line.trimLeft().startsWith('#')) continue;
    final int at = line.indexOf(_separator);
    if (at <= 0) continue;
    final String from = line.substring(0, at);
    final String to = line.substring(at + _separator.length);
    if (from.isEmpty || to.isEmpty) continue;
    items.add((from: from, to: to));
  }
  return items;
}

/// 删掉一份日志。删的只是记录，磁盘上的文件不动。
Future<bool> deleteRenameLog(String path) async {
  try {
    await File(path).delete();
    return true;
  } catch (_) {
    return false;
  }
}

/// 按日志把文件恢复成改名前。
///
/// [onProgress] / [isCancelled] 交给 [restoreRecords]：跨盘恢复一个几 GB 的
/// 文件要几十秒，界面上得能看见条在走、也能喊停。
Future<RestoreResult> restoreRenameLog(
  String path, {
  RestoreProgress? onProgress,
  bool Function()? isCancelled,
}) async {
  final List<RenameRecord> items = await readRenameLog(path);
  return restoreRecords(
    items,
    onProgress: onProgress,
    isCancelled: isCancelled,
  );
}

/// 按「旧路径 → 新路径」的记录反向搬回去。
///
/// 只看磁盘此刻的状态，不信任记录：目标还在才可能恢复，旧名字被别的文件占了
/// 就跳过（宁可不恢复也不覆盖）。
///
/// 入口有两个：日志恢复（记录从文件里读）和底部撤销（记录在内存里，整理
/// 之后没有日志也能撤）。两者做的事完全一样，所以共用这一份。
Future<RestoreResult> restoreRecords(
  List<RenameRecord> items, {
  RestoreProgress? onProgress,
  bool Function()? isCancelled,
}) async {
  if (items.isEmpty) return const RestoreResult();

  // 这一批自己会腾出来的位置。A→B、B→A 互换时，B 虽然此刻还在，但它属于
  // 本批的目标，不能算「被别人占了」。
  final Set<String> vacated = <String>{
    for (final RenameRecord e in items) _key(e.to),
  };
  final List<RenameRecord> ready = <RenameRecord>[];
  int missing = 0;
  int conflict = 0;

  for (final RenameRecord item in items) {
    if (p.equals(item.from, item.to)) continue;
    if (!await _exists(item.to)) {
      missing++;
      continue;
    }
    if (await _exists(item.from) && !vacated.contains(_key(item.from))) {
      conflict++;
      continue;
    }
    ready.add(item);
  }

  final int total = ready.length;
  onProgress?.call(0, total, 0, 0);
  if (ready.isEmpty) {
    return RestoreResult(missing: missing, conflict: conflict);
  }

  // 先全改成临时名再往旧名搬：直接搬的话互换成对的文件会互相覆盖。
  // 临时名和原文件同目录，这一步永远是同盘 rename，不复制数据。
  final List<(RenameRecord, String, bool)> temps =
      <(RenameRecord, String, bool)>[];
  int failed = 0;
  for (final RenameRecord item in ready) {
    final bool directory =
        await FileSystemEntity.type(item.to) == FileSystemEntityType.directory;
    final String temp = _tempPath(item.to);
    if (await _rename(item.to, temp) == null) {
      temps.add((item, temp, directory));
    } else {
      failed++;
    }
  }

  final List<String> restored = <String>[];
  // 整理搬进去的那个文件夹：文件搬回来之后那边可能就空了，收尾时一并清掉。
  final Set<String> emptied = <String>{};
  bool cancelled = false;
  bool Function() stopped = isCancelled ?? () => false;

  /// 取消 / 出错时把临时名放回新名字：宁可停在整理后的位置，也不能让文件
  /// 顶着 `.once-power.restore.tmp` 留在磁盘上。
  Future<void> putBack(int from) async {
    for (int i = from; i < temps.length; i++) {
      await _rename(temps[i].$2, temps[i].$1.to);
    }
  }

  int done = 0;
  for (int i = 0; i < temps.length; i++) {
    final (RenameRecord item, String temp, bool directory) = temps[i];
    if (stopped()) {
      await putBack(i);
      cancelled = true;
      break;
    }
    // 整理是把文件搬进别的文件夹，恢复时那个文件夹可能已经被删掉了，得先建
    // 回来；重命名的目录一定还在，create 对自己已存在的目录是空操作。
    final Object? folderError = await _ensureParent(item.from);
    if (folderError != null) {
      await _rename(temp, item.to);
      failed++;
      done++;
      onProgress?.call(done, total, 0, 0);
      continue;
    }
    try {
      await moveEntity(
        temp,
        item.from,
        directory: directory,
        onProgress: (int copied, int size) =>
            onProgress?.call(done, total, copied, size),
        isCancelled: stopped,
      );
      restored.add(item.from);
      final String dir = p.dirname(item.to);
      // 重命名两边是同一个目录，搬完还是原来那些文件，不该进这个集合。
      if (!p.equals(dir, p.dirname(item.from))) emptied.add(dir);
    } on MoveCancelled {
      // 半成品已由复制过程删掉，临时名还在：放回新名字，连同后面没动的。
      await putBack(i);
      cancelled = true;
      break;
    } catch (_) {
      await _rename(temp, item.to);
      failed++;
    }
    done++;
    onProgress?.call(done, total, 0, 0);
  }

  // 一次整理只往「一层」目标文件夹里搬（日期、分组、类型都是单层名），所以只清
  // 这一层，不往上冒泡：再上一层是用户自己安排的目录，删不删不该由一次恢复决定。
  for (final String dir in emptied) {
    await _removeEmptyDir(dir, items);
  }

  return RestoreResult(
    restored: restored,
    missing: missing,
    conflict: conflict,
    failed: failed,
    cancelled: cancelled,
  );
}

/// 恢复后清掉空出来的目标文件夹。
///
/// 三条保护：只在它真的空了时才删（[Directory.delete] 非递归，里面还有东西会抛
/// 异常）；目录里还有这次没恢复成的文件时自然就抛，留着；**不碰文件原来所在
/// 目录的祖先** —— 按「顶级文件夹」整理时目标可能就是用户的 Pictures 这类目录，
/// 不能因为刚好搬空就把它删了。
Future<void> _removeEmptyDir(String dir, List<RenameRecord> items) async {
  final String key = _key(dir);
  if (key.length <= p.rootPrefix(key).length) return;
  if (items.any((RenameRecord e) => p.isWithin(key, _key(e.from)))) return;
  try {
    await Directory(dir).delete();
  } catch (_) {
    // 还有别的文件、被占用、没权限：留着就好。
  }
}

String _stamp(DateTime time) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${time.year}${two(time.month)}${two(time.day)}'
      '${two(time.hour)}${two(time.minute)}${two(time.second)}';
}

DateTime _timeOf(String name, File file) {
  final RegExpMatch? match = _nameTime.firstMatch(name);
  if (match != null) {
    final int? year = int.tryParse(match.group(1)!);
    if (year != null) {
      return DateTime(
        year,
        int.parse(match.group(2)!),
        int.parse(match.group(3)!),
        int.parse(match.group(4)!),
        int.parse(match.group(5)!),
        int.parse(match.group(6)!),
      );
    }
  }
  final DateTime stat = file.statSync().modified;
  return stat;
}

/// 这份日志记了多少条记录。
Future<int> _countLines(File file) async {
  try {
    final String content = await file.readAsString();
    return const LineSplitter()
        .convert(content)
        .where((String line) => line.contains(_separator))
        .length;
  } catch (_) {
    return 0;
  }
}

/// 路径比较的键：Windows 上大小写不敏感，`D:\a.jpg` 和 `d:\A.JPG` 是同一个。
String _key(String path) => p.canonicalize(path).toLowerCase();

Future<bool> _exists(String path) async =>
    await FileSystemEntity.type(path) != FileSystemEntityType.notFound;

/// 确保 [path] 所在的文件夹存在（整理恢复时旧目录可能已被删掉）。
Future<Object?> _ensureParent(String path) async {
  try {
    await Directory(p.dirname(path)).create(recursive: true);
    return null;
  } catch (e) {
    return e;
  }
}

/// 同目录改名（恢复第一步改成临时名、失败时放回原名都走它）。
Future<Object?> _rename(String from, String to) async {
  try {
    final FileSystemEntityType type = await FileSystemEntity.type(from);
    if (type == FileSystemEntityType.directory) {
      await Directory(from).rename(to);
    } else if (type == FileSystemEntityType.file) {
      await File(from).rename(to);
    } else {
      return 'not found';
    }
    return null;
  } catch (e) {
    return e;
  }
}

String _tempPath(String path) {
  final String base = p.basename(path);
  final String stem = base.length > 32 ? base.substring(0, 32) : base;
  final int stamp = DateTime.now().microsecondsSinceEpoch;
  return p.join(p.dirname(path), '$stem.$stamp.once-power.restore.tmp');
}
