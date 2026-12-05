import 'dart:io';

import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

/// 取 fvp 实际使用的纹理 / 播放器 id。
///
/// video_player 2.14 把 `playerId` 标成了 visibleForTesting，直接写会报警告；
/// fvp 自己也是按 dynamic 读的（老版本只有 `textureId`），这里照它的做法兜底。
int playerIdOf(VideoPlayerController controller) {
  try {
    return (controller as dynamic).playerId as int;
  } catch (_) {
    return -1;
  }
}

/// 播放器纹理登记。
///
/// Flutter 的 hot restart 只重启 Dart isolate，原生进程和 fvp 的播放器都还在，
/// 而且 **不会调用 State.dispose**，所以预览里正在播放的视频会留在后台继续响。
/// 这里的办法是把 textureId 写进一个带当前 pid 的临时文件：
///
/// - 每次播放器拿到 textureId 就登记一次；正常释放时注销；
/// - 下次 `main()` 运行（app 启动 / hot restart）时按 pid 找回本进程留下的
///   textureId，直接让 fvp 按纹理释放原生播放器。
///
/// 按 pid 分文件是为了不误伤同时运行的另一个实例：pid 不同就跳过。
/// 用文件而不是 Dart 静态变量，是因为静态变量也跟着 isolate 一起没了。
const MethodChannel _fvpChannel = MethodChannel('fvp');
const String _filePrefix = 'once_power_players_';

File _sessionFile({Directory? temp, int? processId}) => File(
  '${(temp ?? Directory.systemTemp).path}${Platform.pathSeparator}'
  '$_filePrefix${processId ?? pid}.txt',
);

/// 登记一个正在使用的播放器纹理。
void trackVideoPlayer(int textureId, {Directory? temp, int? processId}) {
  // fvp 的失败 id 是负数，不是真的纹理。
  if (textureId < 0) return;
  try {
    _sessionFile(
      temp: temp,
      processId: processId,
    ).writeAsStringSync('$textureId\n', mode: FileMode.append);
  } catch (_) {
    // 临时目录不可写时最多是热重启残留，不能影响预览本身。
  }
}

/// 正常释放播放器后把它从登记里去掉，避免纹理 id 被复用时误释放。
void untrackVideoPlayer(int textureId, {Directory? temp, int? processId}) {
  if (textureId < 0) return;
  final File file = _sessionFile(temp: temp, processId: processId);
  try {
    if (!file.existsSync()) return;
    final List<String> ids = file
        .readAsStringSync()
        .split('\n')
        .map((String line) => line.trim())
        .where((String line) => line.isNotEmpty && line != '$textureId')
        .toList();
    if (ids.isEmpty) {
      file.deleteSync();
    } else {
      file.writeAsStringSync('${ids.join('\n')}\n');
    }
  } catch (_) {}
}

/// 正常退出时删掉本进程的登记文件，免得每次启动都留一个小文件。
void clearVideoPlayerSessions({Directory? temp, int? processId}) {
  try {
    final File file = _sessionFile(temp: temp, processId: processId);
    if (file.existsSync()) file.deleteSync();
  } catch (_) {}
}

/// 释放本进程上一次 isolate 留下的播放器。
///
/// 在 `main()` 里调用：正常启动时文件不存在，hot restart 时才会读到残留。
/// 只认当前 pid，别的实例（pid 不同）留下的文件不碰。
Future<void> releaseStaleVideoPlayers({
  MethodChannel channel = _fvpChannel,
  Directory? temp,
  int? processId,
}) async {
  final int currentPid = processId ?? pid;
  final Directory directory = temp ?? Directory.systemTemp;
  final List<FileSystemEntity> entries;
  try {
    entries = directory.listSync();
  } catch (_) {
    return;
  }
  for (final FileSystemEntity entry in entries) {
    final String name = entry.uri.pathSegments.last;
    if (!name.startsWith(_filePrefix) || !name.endsWith('.txt')) continue;
    final int? filePid = int.tryParse(
      name.substring(_filePrefix.length, name.length - 4),
    );
    if (filePid != currentPid || entry is! File) continue;

    List<int> textures;
    try {
      textures = entry
          .readAsStringSync()
          .split('\n')
          .map((String line) => int.tryParse(line.trim()))
          .whereType<int>()
          .where((int id) => id >= 0)
          .toList();
    } catch (_) {
      textures = const <int>[];
    }
    for (final int texture in textures) {
      try {
        // fvp 的原生实现按 texture 就能找到播放器，player 参数用不上。
        await channel.invokeMethod<void>('ReleaseRT', <String, int>{
          'player': 0,
          'texture': texture,
        });
      } catch (_) {}
    }
    try {
      entry.deleteSync();
    } catch (_) {}
  }
}
