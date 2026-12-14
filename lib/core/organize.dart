import 'dart:async';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_notification/flutter_notification.dart'
    show NotificationHandle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/constant/key.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/core/log.dart';
import 'package:once_power/core/notification.dart';
import 'package:once_power/core/select.dart';
import 'package:once_power/core/stats.dart';
import 'package:once_power/core/update/normal.dart' show dateOf;
import 'package:once_power/enmu/date.dart';
import 'package:once_power/enmu/organize.dart';
import 'package:once_power/model/notification.dart';
import 'package:once_power/model/rename.dart';
import 'package:once_power/provider/elapsed.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/provider/organize.dart';
import 'package:once_power/provider/scan.dart';
import 'package:once_power/provider/switch.dart';
import 'package:once_power/service/storage.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/src/rust/api/simple.dart';
import 'package:path/path.dart' as p;

/// 正在整理就忽略再次点击：整理是异步的，重入会把同一批文件搬两遍。
bool _running = false;

/// 「取消」按钮置位。[organize] 在每个文件之间、以及跨盘复制的每一块数据
/// 之后都会看它；置位后停止搬后续文件，已搬走的不回滚。
bool _cancelled = false;

/// 按当前模式把勾选的文件搬进各自的文件夹。
///
/// 先把「谁去哪个文件夹」整张表算出来（[_plan]），配置不全就一条错误提示结束，
/// 不会搬到一半才发现后面没目标；然后逐个搬，进度和用时和读取、重命名共用
/// 同一套（通知卡 + 底部「用时」）。
Future<void> organize(WidgetRef ref) async {
  if (_running) return;
  // 读取还没走完时列表只有一半：这时整理只会搬先到的那些，后到的留在原地，
  // 看起来就像「有的文件没动」。
  if (ref.read(scanProvider).running) {
    showOrganizeBusyNotification();
    return;
  }
  final List<FileInfo> files = <FileInfo>[
    for (final FileInfo file in ref.read(sortListProvider))
      if (file.checked) file,
  ];
  if (files.isEmpty) {
    showOrganizeNothingNotification();
    return;
  }

  final Map<String, String> targets = <String, String>{};
  final String? configError = planOrganizeFolders(
    ref.read(currentOrganizeProvider),
    ref.read(targetFolderProvider),
    ref.read(groupFoldersProvider),
    ref.read(typeFoldersProvider),
    (
      type: ref.read(organizeDateTypeProvider),
      shape: ref.read(organizeDateShapeProvider),
      separate: ref.read(organizeDateSeparatorProvider),
    ),
    files,
    targets,
  );
  if (configError != null) {
    showOrganizeConfigNotification(configError);
    return;
  }
  // 目标就是文件现在所在的文件夹：没什么可搬的，别让进度条从 0 走到 0。
  if (targets.isEmpty) {
    showOrganizeNothingNotification();
    return;
  }

  _running = true;
  _cancelled = false;
  final FileList notifier = ref.read(fileListProvider.notifier);
  final Elapsed timer = ref.read(elapsedProvider.notifier);
  final ElapsedToken token = timer.start();
  final int total = targets.length;
  final NotificationHandle handle = showOrganizeNotification(
    total: total,
    onCancel: () => _cancelled = true,
  );
  final List<RenameFailure> failures = <RenameFailure>[];
  final Map<String, RenamedFile> moved = <String, RenamedFile>{};
  final Map<String, int> serials = <String, int>{};
  // 目标文件夹建不出来（没权限、盘符不存在）时，同一个目标的后面几条不用再试。
  final Set<String> badFolders = <String>{};
  final AutoFormat format = AutoFormat.load();
  DateTime noticeAt = DateTime.fromMillisecondsSinceEpoch(0);
  int done = 0;

  // 跨盘复制时由 _moveInto 回调：已复制字节 / 文件总字节。节流到 100ms，
  // 流式复制每块才几十 KB，逐块刷卡片会让测量布局白跑。
  void tick(int copied, int size) {
    final DateTime now = DateTime.now();
    if (now.difference(noticeAt) < const Duration(milliseconds: 100)) return;
    noticeAt = now;
    updateOrganizeProgress(
      handle,
      done: done,
      total: total,
      copied: copied,
      size: size,
    );
  }

  bool cancelled() => _cancelled;

  try {
    for (final FileInfo file in files) {
      // 取消在文件之间生效：后续文件一个都不再动。
      if (_cancelled) break;
      final String? folder = targets[file.id];
      if (folder == null || badFolders.contains(folder)) continue;
      try {
        final String path = await _moveInto(
          file,
          folder,
          format,
          serials,
          onProgress: tick,
          isCancelled: cancelled,
        );
        moved[file.id] = splitPath(path);
      } on _MoveCancelled {
        // 复制中途被取消：半成品已由 _copyFile 删掉，源文件没动，直接收尾。
        break;
      } on _CreateFolderError catch (error) {
        badFolders.add(folder);
        failures.add(
          RenameFailure(original: file.path, message: error.message),
        );
        continue;
      } catch (error) {
        failures.add(
          RenameFailure(
            original: file.path,
            message: tr(
              AppL10n.notifyMoveFailed,
              namedArgs: <String, String>{'err': _reason(error)},
            ),
          ),
        );
        continue;
      }
      done++;
      final DateTime now = DateTime.now();
      if (now.difference(noticeAt) >= const Duration(milliseconds: 100)) {
        noticeAt = now;
        // 这条搬完了，进度条撤掉，只留文件数进度。
        updateOrganizeProgress(handle, done: done, total: total);
      }
    }
  } finally {
    _running = false;
    timer.stop(token);
    notifier.applyMoved(moved);
    // 统计只算真正搬走的：目标建不出来 / 搬失败的那几条还在原地。
    unawaited(
      AppStats.record(StatAction.organize, <String>[
        for (final FileInfo file in files)
          if (moved.containsKey(file.id)) file.path,
      ]),
    );
  }

  finishOrganizeNotification(
    handle,
    total: total,
    moved: moved.length,
    failures: failures,
    cancelled: _cancelled,
  );

  // 和重命名共用一套日志：旧路径 → 新路径，恢复就是反过来搬回去。
  // 只记搬成功的；写文件失败不该影响整理结果，所以不 await。
  if (StorageService.getBoolDefault(AppKeys.saveLog)) {
    unawaited(
      writeRenameLog(<RenameRecord>[
        for (final FileInfo file in files)
          if (moved[file.id] case final RenamedFile to)
            (from: file.path, to: to.path),
      ], action: RenameAction.organize),
    );
  }
}

/// 日期分类的三个设置。放在一个记录里传，免得 [planOrganizeFolders]
/// 的位置参数越加越长；预览和实际整理读同一份 provider 值。
typedef OrganizeDateOptions = ({
  DateType type,
  OrganizeDate shape,
  OrganizeDateSeparate separate,
});

/// 算出「id → 目标文件夹」，供实际整理和列表预览共用。
///
/// 目标等于文件现在所在文件夹的直接不进来：搬到原地等于白搬，还会因为
/// 「目标已存在」给自己加个序号。配置不全时返回要显示的原因（预览不关心）。
///
/// 参数显式传入而不是读 provider：预览这边只有 [ProviderContainer]，而且
/// 整理设置变化的触发由 `renameParamsProvider` 统一负责，这里保持纯函数。
String? planOrganizeFolders(
  OrganizeMode mode,
  String targetFolder,
  Map<String, String> groupFolders,
  Map<String, String> typeFolders,
  OrganizeDateOptions dateOptions,
  List<FileInfo> files,
  Map<String, String> targets,
) {
  void put(FileInfo file, String folder) {
    if (folder.isEmpty) return;
    if (p.equals(p.normalize(folder), p.normalize(file.folder))) return;
    targets[file.id] = folder;
  }

  switch (mode) {
    case OrganizeMode.normal:
      if (targetFolder.isEmpty) return tr(AppL10n.notifyOrganizeTargetEmpty);
      for (final FileInfo file in files) {
        put(file, targetFolder);
      }
    case OrganizeMode.group:
      if (groupFolders.isEmpty) return tr(AppL10n.notifyOrganizeGroupEmpty);
      for (final FileInfo file in files) {
        // 没设组的文件不知道去哪个文件夹，跳过而不是塞进第一个组的目录。
        if (file.group.isEmpty) continue;
        put(file, groupFolders[file.group] ?? '');
      }
    case OrganizeMode.type:
      if (typeFolders.isEmpty) return tr(AppL10n.notifyOrganizeTypeEmpty);
      for (final FileInfo file in files) {
        put(file, typeFolders[file.fileType.name] ?? '');
      }
    case OrganizeMode.top:
      for (final FileInfo file in files) {
        put(file, topFolderOf(file.path));
      }
    case OrganizeMode.date:
      for (final FileInfo file in files) {
        final String name = _dateFolder(file, dateOptions);
        // 目标文件夹没填就按文件自己所在的目录分日期，和旧版一致。
        put(
          file,
          name.isEmpty
              ? ''
              : p.join(targetFolder.isEmpty ? file.folder : targetFolder, name),
        );
      }
  }
  return null;
}

/// 顶级文件夹：整条路径里第一个「有意义的」目录。
///
/// Windows 下 C 盘的 `Users/<名字>/Pictures` 这类系统常用目录取到常用目录那一层，
/// 其它盘取第一层目录；macOS / Linux 取 `/Users/<名字>/<常用目录>` 或根下第一层。
/// 只做粗分类，取错一层最多是文件夹偏上一级，不会丢文件。
String topFolderOf(String filePath) {
  final String separator = Platform.pathSeparator;
  final List<String> parts = filePath
      .split(separator)
      .where((String e) => e.isNotEmpty)
      .toList();
  const Set<String> commonDirs = <String>{
    'Documents',
    'Pictures',
    'Downloads',
    'Music',
    'Videos',
    'Desktop',
  };

  if (Platform.isWindows) {
    if (parts.isEmpty) return filePath;
    final String disk = parts[0];
    if (disk.toUpperCase() == 'C:') {
      // C:\Pictures
      if (parts.length >= 2 && commonDirs.contains(parts[1])) {
        return '$disk$separator${parts[1]}';
      }
      // C:\Users\名字\Pictures：取到常用目录，别把整个用户目录当目标
      if (parts.length >= 4 &&
          parts[1] == 'Users' &&
          commonDirs.contains(parts[3])) {
        return '$disk${separator}Users$separator${parts[2]}$separator${parts[3]}';
      }
    }
    // 其它情况：盘符下第一层目录（C:\Program Files 这类）
    return parts.length >= 2 ? '$disk$separator${parts[1]}' : '$disk$separator';
  }

  final String home = Platform.isMacOS ? 'Users' : 'home';
  final int homeIndex = parts.indexOf(home);
  if (homeIndex != -1 && parts.length > homeIndex + 2) {
    final List<String> rest = parts.sublist(homeIndex + 2);
    final int top = rest.indexWhere(commonDirs.contains);
    if (top != -1) {
      return p.join(
        separator,
        parts.take(homeIndex + 2 + top + 1).join(separator),
      );
    }
  }
  return parts.isEmpty ? filePath : p.join(separator, parts.first);
}

/// 日期分类的文件夹名，按「日期类型 / 细分 / 分隔符」三个设置拼出来。
///
/// 时间戳口径沿用 [dateOf]（exif 按 UTC，文件系统时间按本地），和重命名的
/// `{日期}` 部分完全一致；拿不到日期就返回空串，这条文件跳过。
String _dateFolder(FileInfo file, OrganizeDateOptions options) {
  final DateTime? date = dateOf(options.type, file);
  if (date == null) return '';

  final String y = date.year.toString().padLeft(4, '0');
  final String m = date.month.toString().padLeft(2, '0');
  final String d = date.day.toString().padLeft(2, '0');
  final (List<String> parts, List<String> units) = switch (options.shape) {
    OrganizeDate.ymd => (<String>[y, m, d], <String>['年', '月', '日']),
    OrganizeDate.ym => (<String>[y, m], <String>['年', '月']),
    OrganizeDate.y => (<String>[y], <String>['年']),
    OrganizeDate.m => (<String>[m], <String>['月']),
  };
  return switch (options.separate) {
    OrganizeDateSeparate.none => parts.join(),
    // 「2026年11月29日」「2026 年 11 月 29 日」：单位跟着日期段走，不写死三段。
    OrganizeDateSeparate.chinese => <String>[
      for (int i = 0; i < parts.length; i++) '${parts[i]}${units[i]}',
    ].join(),
    OrganizeDateSeparate.chineseSpace => <String>[
      for (int i = 0; i < parts.length; i++) '${parts[i]} ${units[i]}',
    ].join(' '),
    OrganizeDateSeparate.space => parts.join(' '),
    OrganizeDateSeparate.dash => parts.join('-'),
    OrganizeDateSeparate.underline => parts.join('_'),
  };
}

/// 目标文件夹建不出来。单独一类：同一个目标后面几条不用再试。
class _CreateFolderError implements Exception {
  const _CreateFolderError(this.message);
  final String message;
}

/// 跨盘复制中途被取消。和真正的失败区分开：不记失败、不回滚已搬的。
class _MoveCancelled implements Exception {
  const _MoveCancelled();
}

/// 把 [file] 搬进 [folder]，返回落地的完整路径。
///
/// 目标已有同名条目时按「同名时自动重命名」的格式加序号 —— 整理不能给人
/// 「覆盖掉一个文件」的机会，所以这里不像重命名那样可以配成失败。
///
/// [onProgress] 只在跨盘流式复制时回调（copied / size 字节）；[isCancelled]
/// 在复制每一块之后检查，让用户能在大文件移动中途喊停。
Future<String> _moveInto(
  FileInfo file,
  String folder,
  AutoFormat format,
  Map<String, int> serials, {
  required void Function(int copied, int size) onProgress,
  required bool Function() isCancelled,
}) async {
  final Directory dir = Directory(folder);
  if (!await dir.exists()) {
    try {
      await dir.create(recursive: true);
    } catch (error) {
      throw _CreateFolderError(
        tr(
          AppL10n.notifyCreateFolderFailed,
          namedArgs: <String, String>{'err': _reason(error)},
        ),
      );
    }
  }

  final String full = file.ext.isEmpty ? file.name : '${file.name}.${file.ext}';
  String path = p.join(folder, full);
  if (await _exists(path)) {
    path = await _uniquePath(file, folder, format, serials);
  }
  await _moveEntity(
    file,
    file.path,
    path,
    onProgress: onProgress,
    isCancelled: isCancelled,
  );
  return path;
}

/// 目标被占了：`名字_01`、`名字_02`……按「原名 + 序号」往后找，不是在上一次
/// 结果上继续拼（那样会得到 `a_1_2`）。序号按「目标文件夹 + 原名」记着，
/// 同名的一批文件不用每条都从 1 试。
Future<String> _uniquePath(
  FileInfo file,
  String folder,
  AutoFormat format,
  Map<String, int> serials,
) async {
  final String key = p.join(folder, file.name);
  int serial = serials[key] ?? 1;
  while (true) {
    final String name = '${file.name}${format.at(serial)}';
    final String path = p.join(
      folder,
      file.ext.isEmpty ? name : '$name.${file.ext}',
    );
    serial++;
    if (!await _exists(path)) {
      serials[key] = serial;
      return path;
    }
  }
}

/// 实际搬动。同一个盘直接 rename（不动数据，也没有字节进度）；跨盘只能复制
/// 再删源 —— 这一步对大文件很慢，改成流式逐块复制以便报进度、响应取消。
Future<void> _moveEntity(
  FileInfo file,
  String from,
  String to, {
  required void Function(int copied, int size) onProgress,
  required bool Function() isCancelled,
}) async {
  if (_sameRoot(from, to)) {
    if (file.fileType == FileType.folder) {
      await Directory(from).rename(to);
    } else {
      await File(from).rename(to);
    }
    return;
  }
  if (file.fileType == FileType.folder) {
    await _copyFolder(
      Directory(from),
      Directory(to),
      onProgress: onProgress,
      isCancelled: isCancelled,
    );
    await Directory(from).delete(recursive: true);
    return;
  }
  await _copyFile(
    File(from),
    File(to),
    onProgress: onProgress,
    isCancelled: isCancelled,
  );
  // 复制完整才删源：中途取消 / 出错时源文件都还在。
  await File(from).delete();
}

/// 跨盘流式复制单个文件：逐块写目标，边写边报字节进度，每块查一次取消。
///
/// 不用 [File.copy] 是因为它没有进度回调，大文件搬几十秒通知卡在 0 不动。
/// 取消时删掉半成品目标（源文件由调用方保留），这样重试不会撞上残文件。
Future<void> _copyFile(
  File source,
  File target, {
  required void Function(int copied, int size) onProgress,
  required bool Function() isCancelled,
}) async {
  final int size = await source.length();
  final IOSink sink = target.openWrite();
  int copied = 0;
  bool done = false;
  try {
    // openRead 默认按块流出（约 64KB）：逐块写目标，边写边报进度，每块查取消。
    await for (final List<int> chunk in source.openRead()) {
      if (isCancelled()) throw const _MoveCancelled();
      sink.add(chunk);
      copied += chunk.length;
      onProgress(copied, size);
    }
    await sink.flush();
    done = true;
  } finally {
    await sink.close();
    // 没写完就是取消或出错：删掉半成品，源文件保持原样。
    if (!done) {
      try {
        if (await target.exists()) await target.delete();
      } catch (_) {
        // 删不掉也不覆盖原错误：下次整理会用 _uniquePath 绕开它。
      }
    }
  }
}

Future<void> _copyFolder(
  Directory source,
  Directory target, {
  required void Function(int copied, int size) onProgress,
  required bool Function() isCancelled,
}) async {
  await target.create(recursive: true);
  await for (final FileSystemEntity entity in source.list()) {
    if (isCancelled()) throw const _MoveCancelled();
    final String to = p.join(target.path, p.basename(entity.path));
    if (entity is Directory) {
      await _copyFolder(
        entity,
        Directory(to),
        onProgress: onProgress,
        isCancelled: isCancelled,
      );
    } else if (entity is File) {
      await _copyFile(
        entity,
        File(to),
        onProgress: onProgress,
        isCancelled: isCancelled,
      );
    }
  }
}

/// 同一个盘符 / 挂载点：rename 是原子的，不会出现「复制了一半」。
bool _sameRoot(String a, String b) =>
    p.rootPrefix(p.normalize(a)).toLowerCase() ==
    p.rootPrefix(p.normalize(b)).toLowerCase();

Future<bool> _exists(String path) async =>
    await FileSystemEntity.type(path) != FileSystemEntityType.notFound;

String _reason(Object error) => error is FileSystemException
    ? (error.osError?.message ?? error.message)
    : '$error';

/* ------------------------------ 删除 ------------------------------ */

/// 删除勾选项：整批丢进回收站，成功后才从列表里拿掉。
///
/// 先删后移除：删失败还留在列表里，用户能看见自己没删掉什么；旧版是先移除
/// 再删，删除失败时文件其实还在、列表里却没了。
Future<void> deleteSelectedFiles(WidgetRef ref) async {
  final ProviderContainer container = ProviderScope.containerOf(
    ref.context,
    listen: false,
  );
  final List<FileInfo> files = <FileInfo>[
    for (final FileInfo file in container.read(sortListProvider))
      if (file.checked) file,
  ];
  if (files.isEmpty) {
    showDeleteNothingCheckedNotification();
    return;
  }
  final String? error = await deleteAllToTrash(
    filePaths: <String>[for (final FileInfo file in files) file.path],
  );
  if (error != null) {
    showDeleteErrorNotification(error);
    return;
  }
  removeFilesBy(container, <String>[
    for (final FileInfo file in files) file.id,
  ]);
  showDeleteNotification(
    tr(
      AppL10n.notifyDeleteSelectedNum,
      namedArgs: <String, String>{'count': '${files.length}'},
    ),
  );
}

/// 删除勾选文件夹下面的空文件夹（递归到底，删完子目录再看父目录）。
///
/// 勾的这个文件夹自己是空的话也一起删 —— 用户的意思是「这些文件夹里的空的
/// 都清掉」，一个空壳留着没意义；它被删掉后列表里对应那条也一起移除。
Future<void> deleteEmptyFolders(WidgetRef ref) async {
  final ProviderContainer container = ProviderScope.containerOf(
    ref.context,
    listen: false,
  );
  final List<FileInfo> folders = <FileInfo>[
    for (final FileInfo file in container.read(sortListProvider))
      if (file.checked && file.fileType == FileType.folder) file,
  ];
  if (folders.isEmpty) {
    showDeleteNothingCheckedNotification();
    return;
  }

  final List<String> errors = <String>[];
  int count = 0;
  for (final FileInfo file in folders) {
    count += await _deleteEmptyIn(file.path, errors);
  }

  // 自己被删掉的条目要移出列表，不然点它会报「已不存在」。
  final List<String> gone = <String>[];
  for (final FileInfo file in folders) {
    if (!await Directory(file.path).exists()) gone.add(file.id);
  }
  if (gone.isNotEmpty) removeFilesBy(container, gone);

  if (errors.isNotEmpty) {
    showDeleteErrorNotification(errors.first);
    return;
  }
  if (count == 0) {
    showDeleteNothingNotification();
    return;
  }
  showDeleteNotification(
    tr(
      AppL10n.notifyDeleteEmptyNum,
      namedArgs: <String, String>{'count': '$count'},
    ),
  );
}

Future<int> _deleteEmptyIn(String path, List<String> errors) async {
  final Directory dir = Directory(path);
  if (!await dir.exists()) return 0;

  int count = 0;
  for (final FileSystemEntity entity in await dir.list().toList()) {
    if (entity is Directory) count += await _deleteEmptyIn(entity.path, errors);
  }
  // 子目录都处理完再看自己：这时还空着才是真的空了。
  if (!await dir.list().isEmpty) return count;

  final String? error = await deleteToTrash(filePath: path);
  if (error != null) {
    errors.add('$path: $error');
    return count;
  }
  return count + 1;
}
