import 'dart:io';
import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_notification/flutter_notification.dart'
    show NotificationHandle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/constant/key.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/core/notification.dart';
import 'package:once_power/core/update/normal.dart' show sanitizeName;
import 'package:once_power/core/update/update.dart';
import 'package:once_power/model/notification.dart';
import 'package:once_power/model/rename.dart';
import 'package:once_power/provider/elapsed.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/provider/scan.dart';
import 'package:once_power/provider/undo.dart';
import 'package:once_power/service/storage.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:path/path.dart' as p;

/// 正在跑就忽略再次点击。重命名是异步的，连点两下会把同一批文件搬两遍。
bool _running = false;

/// 执行重命名。[isUndo] 为 true 时按 [originPathsProvider] 搬回原路径。
///
/// 整个过程分两步：先全部改成临时名，再改成目标名。一步到位的话，
/// `a→b` 和 `b→a` 这种互换会互相踩 —— 先改的那个把后面那个的目标名占了，
/// 后面那个只能被判成「已存在」，明明两个文件都在列表里。
Future<void> rename(WidgetRef ref, {bool isUndo = false}) async {
  if (_running) return;
  // 读取还没走完时列表只有一半：这时改名，先到的那些会改掉、后到的还是原名，
  // 等于改了一半，撤销记录也对不上后面的条目。等读完再说。
  if (ref.read(scanProvider).running) {
    showInfoNotification(
      tr(AppL10n.notifyReading),
      tr(AppL10n.notifyRenameBusy),
    );
    return;
  }
  // 容器先拿到手：await 之后原 widget 可能已经销毁，容器还活着。
  final ProviderContainer container = ProviderScope.containerOf(
    ref.context,
    listen: false,
  );
  final FileList notifier = ref.read(fileListProvider.notifier);
  final List<FileInfo> files = <FileInfo>[
    for (final FileInfo file in ref.read(sortListProvider))
      if (file.checked) file,
  ];
  if (files.isEmpty) return;

  final bool cancelEmpty = StorageService.getBoolDefault(AppKeys.cancelRename);
  final bool autoRename = StorageService.getBoolDefault(AppKeys.autoRename);
  final _AutoFormat format = _AutoFormat.load();

  final Map<String, String> recorded = ref.read(originPathsProvider);
  // 要动的那批：id → 目标路径，以及 id → 此刻的路径（撤销记录要用，
  // 回写之后 file.path 就变成新的了，不能那时候再取）。
  final Map<String, String> targets = <String, String>{};
  final Map<String, String> origins = <String, String>{};
  for (final FileInfo file in files) {
    if (isUndo) {
      final String? origin = recorded[file.id];
      if (origin == null || origin == file.path) continue;
      targets[file.id] = origin;
      origins[file.id] = file.path;
      continue;
    }
    if (cancelEmpty && file.newName.isEmpty) continue;
    final String target = _targetPath(file);
    if (target == file.path) continue;
    // 名字清空、后缀又没变时目标会变成 `.jpg`，等于把名字整个删掉；
    // 这种结果不像是用户要的，跳过（和 update/normal.dart 的约定一致）。
    if (file.newName.isEmpty && file.newExt == file.ext) continue;
    if (target.isEmpty) continue;
    targets[file.id] = target;
    origins[file.id] = file.path;
  }

  if (targets.isEmpty) {
    showRenameNothingNotification(isUndo: isUndo);
    return;
  }

  _running = true;
  // 底部「用时」跟着这次重命名走：不起表的话它还停在扫描用的那几秒。
  final Elapsed timer = ref.read(elapsedProvider.notifier);
  final ElapsedToken token = timer.start();
  final int total = targets.length;
  final NotificationHandle handle = showRenameNotification(
    isUndo: isUndo,
    total: total,
  );
  final List<RenameFailure> failures = <RenameFailure>[];
  final Map<String, String> temps = <String, String>{};
  final Map<String, RenamedFile> done = <String, RenamedFile>{};
  try {
    // 第一步：全部先改成临时名。
    for (final FileInfo file in files) {
      final String? target = targets[file.id];
      if (target == null) continue;
      final String temp = _tempPath(file);
      final Object? error = await _move(file, file.path, temp);
      if (error != null) {
        failures.add(_failure(file.path, target, error));
        continue;
      }
      temps[file.id] = temp;
    }
    if (temps.isNotEmpty) notifier.setTempPaths(temps);

    // 第二步：临时名 → 目标名。
    final Map<String, int> counters = <String, int>{};
    int count = 0;
    for (final FileInfo file in files) {
      final String? temp = temps[file.id];
      final String? target = targets[file.id];
      if (temp == null || target == null) continue;
      String path = target;
      // 目标被占了：开了「同名时自动重命名」就往后找空位。撤销不加序号 ——
      // 要的就是原来那个位置，加个 `_01` 不叫撤销。
      if (await _exists(path)) {
        if (isUndo || !autoRename) {
          failures.add(_existsFailure(file.path, path));
          // 临时名不能留着：搬回原名，至少在列表里的这条还找得到。
          await _move(file, temp, file.path);
          continue;
        }
        path = await _autoPath(file, target, format, counters);
      }
      final Object? error = await _move(file, temp, path);
      if (error != null) {
        failures.add(_failure(file.path, path, error));
        await _move(file, temp, file.path);
        continue;
      }
      done[file.id] = _resultOf(path);
      updateRenameProgress(handle, isUndo: isUndo, done: ++count, total: total);
    }
  } finally {
    _running = false;
    timer.stop(token);
    notifier.applyRenamed(done);
    // 没落地的那几条临时路径要清掉，不然状态里留着已经不存在的路径。
    notifier.clearTempPaths(<String>[
      for (final String id in temps.keys)
        if (!done.containsKey(id)) id,
    ]);
  }

  // 撤销记录：改成功的记住原路径，撤销成功的把记录删掉。
  //
  // 只在真有变化时才动 provider：全部失败时列表要原样停着，撤销按钮
  // 也不该因为一次失败的操作冒出来。
  final OriginPaths history = container.read(originPathsProvider.notifier);
  for (final MapEntry<String, String> entry in origins.entries) {
    if (!done.containsKey(entry.key)) continue;
    if (isUndo) {
      history.removeAll(<String>[entry.key]);
    } else {
      history.putIfAbsent(entry.key, entry.value);
    }
  }

  // 原名变了，面板里的匹配 / 前缀这些要按新名字重新算一遍。
  updateNameBy(container);
  finishRenameNotification(
    handle,
    isUndo: isUndo,
    total: total,
    failures: failures,
  );
}

/// 重命名后应该在的完整路径。名字和后缀都空时返回空串（这种目标拼不出来）。
String _targetPath(FileInfo file) {
  final String full = _fullName(file.newName, file.newExt);
  return full.isEmpty ? '' : p.join(file.folder, full);
}

String _fullName(String name, String ext) => ext.isEmpty ? name : '$name.$ext';

/// 临时名：`原名.<id>.<时间戳>.once-power.tmp.<后缀>`。
///
/// 中间那两段保证唯一（同一毫秒、同名也不会撞）。原名只留前 32 个字符：
/// Windows 的路径总长有限制，原名本来就很长时，再拼上 id 和时间戳会直接
/// 失败。后缀放在最后，系统仍按原来的类型处理这个文件。
String _tempPath(FileInfo file) {
  final String stem = file.name.length > 32
      ? file.name.substring(0, 32)
      : file.name;
  final String temp =
      '$stem.${sanitizeName(file.id)}.'
      '${DateTime.now().millisecondsSinceEpoch}.once-power.tmp';
  return p.join(file.folder, _fullName(temp, file.ext));
}

/// 目标被占用时往后找第一个空位：`名字_01`、`名字_02`……
///
/// 序号从 [counters] 记下的位置接着数，不必每条都从 1 重试。名字是
/// 「原名 + 序号」而不是在上一次结果上继续拼 —— 旧版那样会得到 `a_1_2`。
Future<String> _autoPath(
  FileInfo file,
  String target,
  _AutoFormat format,
  Map<String, int> counters,
) async {
  int serial = counters[target] ?? 1;
  while (true) {
    final String path = p.join(
      file.folder,
      _fullName('${file.newName}${format.at(serial)}', file.newExt),
    );
    serial++;
    if (!await _exists(path)) {
      counters[target] = serial;
      return path;
    }
  }
}

/// 改名用的实际动作：文件夹要按目录改，文件按文件改。
///
/// 返回 null 表示成功，否则是抛出来的异常 —— 交给调用方决定是记错误还是
/// 回滚，这里不吞也不弹通知。
Future<Object?> _move(FileInfo file, String from, String to) async {
  try {
    if (file.fileType == FileType.folder) {
      await Directory(from).rename(to);
    } else {
      await File(from).rename(to);
    }
    return null;
  } catch (error) {
    return error;
  }
}

/// 目标路径是否已被占用。文件夹和文件都算：`a.jpg` 改名成 `b`，而 `b` 是
/// 个文件夹时同样不能覆盖。
Future<bool> _exists(String path) async =>
    await FileSystemEntity.type(path) != FileSystemEntityType.notFound;

/// 路径 → 「名字 + 后缀」，口径和 Rust 侧 `split_name_ext` 完全一致。
///
/// 不能用 `path.basenameWithoutExtension`：它把 `.gitignore` 当成「名字
/// .gitignore、没有后缀」，而扫描时 Rust 给的是「空名字 + 后缀 gitignore」。
/// 两边不一致的话，同一个文件改名前后的名字会莫名其妙地多出 / 少掉一个点。
RenamedFile _resultOf(String path) {
  final String base = p.basename(path);
  final int dot = base.lastIndexOf('.');
  if (dot < 0) return RenamedFile(name: base, ext: '', path: path);
  // 以点结尾（`readme.`）：整段都是名字。
  if (dot + 1 == base.length) {
    return RenamedFile(name: base.substring(0, dot), ext: '', path: path);
  }
  // 点在最前：`.gitignore` → 空名字 + 后缀 gitignore。
  if (dot == 0) {
    return RenamedFile(name: '', ext: base.substring(1), path: path);
  }
  return RenamedFile(
    name: base.substring(0, dot),
    ext: base.substring(dot + 1),
    path: path,
  );
}

/// 一次改名失败。[path] 是动手前的路径（提示里要指明是哪一条），[target]
/// 是想去的位置（判断「目录还在不在」要用它）。
RenameFailure _failure(String path, String target, Object error) {
  if (error is PathNotFoundException) {
    return RenameFailure(
      original: p.basename(path),
      message: tr(
        AppL10n.notifyNotExists,
        namedArgs: {'folder': p.dirname(target)},
      ),
    );
  }
  final String message = error is FileSystemException
      ? (error.osError?.message ?? error.message)
      : '$error';
  return RenameFailure(
    original: p.basename(path),
    message: tr(AppL10n.notifyRenameErrorInfo, namedArgs: {'err': message}),
  );
}

/// 目标名已经被别的条目占了，又没有开「同名时自动重命名」。
RenameFailure _existsFailure(String path, String target) => RenameFailure(
  original: p.basename(path),
  message: tr(AppL10n.notifyExists, namedArgs: {'name': p.basename(target)}),
);

/// 「同名时自动重命名」的序列格式：前缀 + 序号 + 后缀。
class _AutoFormat {
  const _AutoFormat({
    required this.prefix,
    required this.digits,
    required this.suffix,
  });

  factory _AutoFormat.load() => _AutoFormat(
    prefix: StorageService.getString(AppKeys.autoRenamePrefix) ?? '_',
    // 位数存成 0 的话序号整段消失，重名时会一直算出同一个名字（死循环），
    // 兜底成至少 1 位。
    digits: math.max(1, StorageService.getInt(AppKeys.autoRenameNum) ?? 2),
    suffix: StorageService.getString(AppKeys.autoRenameSuffix) ?? '',
  );

  final String prefix;
  final int digits;
  final String suffix;

  String at(int serial) =>
      '$prefix${serial.toString().padLeft(digits, '0')}$suffix';
}
