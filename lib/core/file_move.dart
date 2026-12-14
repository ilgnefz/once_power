import 'dart:io';

import 'package:path/path.dart' as p;

/// 搬动时的字节进度：已复制多少、这个文件总共多少。
typedef MoveProgress = void Function(int copied, int size);

/// 搬动中途被用户喊停。
///
/// 和真正的失败分开：取消不是错误，调用方多半只想报「停在了哪」，不要算失败。
class MoveCancelled implements Exception {
  const MoveCancelled();
}

/// 同一个盘符 / 挂载点：`rename` 是原子的，不动一个字节数据。
bool sameRoot(String a, String b) =>
    p.rootPrefix(p.normalize(a)).toLowerCase() ==
    p.rootPrefix(p.normalize(b)).toLowerCase();

/// 把 [from] 搬到 [to]。
///
/// 同盘直接 `rename`（瞬时，没有字节进度）；跨盘只能复制再删源 —— 这一步对
/// 大文件很慢，所以逐块复制，边写边回调进度，每块查一次取消。复制完整才删源：
/// 中途取消 / 出错时源都还在。
///
/// [directory] 由调用方给，不在这里 stat：整理时 [FileInfo] 已经知道类型，
/// 恢复时是从日志里的路径推的，多一次系统调用没有必要。
///
/// 出错直接抛，由调用方决定记失败还是回滚；[MoveCancelled] 也是抛出来的，
/// 但它不是错误 —— 捕获方要单独处理。
Future<void> moveEntity(
  String from,
  String to, {
  required bool directory,
  required MoveProgress onProgress,
  required bool Function() isCancelled,
}) async {
  if (sameRoot(from, to)) {
    if (directory) {
      await Directory(from).rename(to);
    } else {
      await File(from).rename(to);
    }
    return;
  }
  if (directory) {
    await copyFolder(
      Directory(from),
      Directory(to),
      onProgress: onProgress,
      isCancelled: isCancelled,
    );
    await Directory(from).delete(recursive: true);
    return;
  }
  await copyFile(
    File(from),
    File(to),
    onProgress: onProgress,
    isCancelled: isCancelled,
  );
  await File(from).delete();
}

/// 跨盘流式复制单个文件：逐块写目标，边写边报字节进度，每块查一次取消。
///
/// 不用 [File.copy] 是因为它没有进度回调，大文件搬几十秒通知卡在 0 不动。
/// 取消 / 出错时删掉半成品目标（源文件由调用方保留），重试不会撞上残文件。
Future<void> copyFile(
  File source,
  File target, {
  required MoveProgress onProgress,
  required bool Function() isCancelled,
}) async {
  final int size = await source.length();
  final IOSink sink = target.openWrite();
  int copied = 0;
  bool done = false;
  try {
    // openRead 默认按块流出（约 64KB）：逐块写目标，每块查取消。
    await for (final List<int> chunk in source.openRead()) {
      if (isCancelled()) throw const MoveCancelled();
      sink.add(chunk);
      copied += chunk.length;
      onProgress(copied, size);
    }
    await sink.flush();
    done = true;
  } finally {
    await sink.close();
    if (!done) {
      try {
        if (await target.exists()) await target.delete();
      } catch (_) {
        // 删不掉也不覆盖原错误：下次会绕开它。
      }
    }
  }
}

/// 跨盘复制整个文件夹。
///
/// 进度按「每个文件各自 0→size」报，不累计成整棵树的总量：树的总字节要先
/// 递归统计一遍，文件夹大时这一遍本身就慢，而且用户关心的是「当前这个文件
/// 走到哪了」。
Future<void> copyFolder(
  Directory source,
  Directory target, {
  required MoveProgress onProgress,
  required bool Function() isCancelled,
}) async {
  await target.create(recursive: true);
  await for (final FileSystemEntity entity in source.list()) {
    if (isCancelled()) throw const MoveCancelled();
    final String to = p.join(target.path, p.basename(entity.path));
    if (entity is Directory) {
      await copyFolder(
        entity,
        Directory(to),
        onProgress: onProgress,
        isCancelled: isCancelled,
      );
    } else if (entity is File) {
      await copyFile(
        entity,
        File(to),
        onProgress: onProgress,
        isCancelled: isCancelled,
      );
    }
  }
}
