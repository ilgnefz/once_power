import 'dart:io';

import 'package:path/path.dart' as p;

/// 软件数据目录的候选位置。
///
/// 软件目录优先：绿色版解压即用，日志和缓存就在 exe 旁边，用户找得到；
/// 装进 Program Files 时 exe 目录通常不可写，退回 `%LOCALAPPDATA%\OncePower`。
/// 两个目录同名，读取时两处都扫，旧数据不会因为换了安装位置凭空消失。
List<Directory> appDataCandidates(String name) {
  final List<Directory> dirs = <Directory>[
    Directory(p.join(p.dirname(Platform.resolvedExecutable), name)),
  ];
  final String? appData = Platform.environment['LOCALAPPDATA'];
  if (appData != null && appData.isNotEmpty) {
    dirs.add(Directory(p.join(appData, 'OncePower', name)));
  }
  return dirs;
}

/// 第一个能写进去的候选目录；都写不进去返回 null，调用方按「这次不存」处理。
///
/// [probeName] 是探测用的临时文件名：两处目录可能一个能写一个不能，光看
/// 目录存在不够 —— `create` 成功但文件写不进去的情况（只读盘、权限受限）也
/// 要能识别出来。
Directory? writableAppDataDirectory(String name, {String? probeName}) {
  for (final Directory dir in appDataCandidates(name)) {
    try {
      dir.createSync(recursive: true);
      final File probe = File(
        p.join(dir.path, probeName ?? '.once-power-probe'),
      );
      probe.writeAsStringSync('');
      probe.deleteSync();
      return dir;
    } catch (_) {
      continue;
    }
  }
  return null;
}

/// 已经存在的候选目录。读取时两处都读，不判断能否写。
List<Directory> existingAppDataDirectories(String name) => <Directory>[
  for (final Directory dir in appDataCandidates(name))
    if (dir.existsSync()) dir,
];
