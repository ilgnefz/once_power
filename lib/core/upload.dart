import 'dart:io';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/constant/key.dart';
import 'package:once_power/core/file_dialog.dart';
import 'package:once_power/core/folder_picker.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/provider/scan.dart';
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/provider/tv.dart';
import 'package:once_power/provider/undo.dart';
import 'package:once_power/service/storage.dart';

import 'file.dart';

// class _DropValue(final String name, final String? path);
class _Condition(final bool addSubfolder, final bool addSelf);

Future<void> clearList(WidgetRef ref) async {
  final bool isAppend = ref.read(isAppendProvider);
  // 先清空再停：`stop()` 收尾时会触发一次重算，列表已空就直接返回，
  // 不会为马上要被丢掉的文件白算一遍名字。
  if (!isAppend) {
    ref.read(fileListProvider.notifier).clear();
    // 列表都没了，撤销记录里那些 id 再也对不上任何文件。
    ref.read(originPathsProvider.notifier).clear();
    // 影视视图的分组顺序 / 改名 / 保留的空组也一并作废：这批视频已经走了，
    // 下一批不该顶着上一批的名字（重启后从磁盘恢复的那份也要清掉）。
    ref.read(tvGroupLayoutProvider.notifier).reset();
  }
  // 上一次扫描可能还在跑：它会把旧批次继续追加进来，而且 `Scan.start`
  // 看到 running 为 true 会直接忽略这次新拖入的路径。
  // quiet：这次停下是被新一批顶掉的，不要弹「已取消读取」。
  await ref.read(scanProvider.notifier).stop(discard: !isAppend, quiet: true);
}

/// 「添加文件」按钮：选一批文件（不限格式），和拖入走同一条路。
Future<void> pickerFiles(WidgetRef ref) async {
  final List<String> paths = await pickFiles();
  if (paths.isEmpty) return;
  await clearList(ref);
  getFileInfo(ref, paths, added: paths.length);
}

/// 系统右键菜单传进来的路径：菜单以 Player 模式一次把所有选中项交给本进程，
/// 所以这里收到的是一整批。启动时还没有 WidgetRef，用 [ProviderContainer] 读同一
/// 组开关，文件夹展开规则与拖入完全一致（见 [_handleFolder]）。
///
/// 有两个入口：冷启动时 `main(args)` 直接把命令行参数交进来；软件已经开着时，
/// 第二个进程由 `windows/runner/main.cpp` 把路径经 WM_COPYDATA 转给旧窗口，
/// 再由 `main.dart` 的通道回调交进来。两条路都不 clearList——右键的语义是往
/// 当前列表追加，而不是替换整批工作区。
Future<void> openPathsFromArgs(
  ProviderContainer container,
  List<String> paths,
) async {
  final bool addFolder = container.read(isAddFolderProvider);
  final bool addSubfolder = container.read(isAddSubfolderProvider);
  final bool addSelf = StorageService.getBoolDefault(AppKeys.addSelf);
  final List<String> expanded = <String>[];
  int added = 0;
  // Explorer 代入 `%1` 时不保证给路径加引号：带空格的路径会被命令行拆成几段
  // （`C:\a b\x.png` → `C:\a`、`b\x.png`），逐段判断类型只会全部落空，表现就是
  // 「右键什么都不读」。这里对认不出来的参数按空格往后拼，拼出真实存在的路径
  // 就收下；带引号的多选传进来的本来就是完整路径，不会走到这条分支。
  for (int i = 0; i < paths.length; i++) {
    String path = paths[i];
    FileSystemEntityType type = await FileSystemEntity.type(path);
    if (type == FileSystemEntityType.notFound) {
      for (int j = i + 1; j < paths.length; j++) {
        path = '$path ${paths[j]}';
        type = await FileSystemEntity.type(path);
        if (type != FileSystemEntityType.notFound) {
          i = j;
          break;
        }
      }
    }
    if (type == FileSystemEntityType.file) {
      expanded.add(path);
      added++;
    } else if (type == FileSystemEntityType.directory) {
      added++;
      if (addFolder) {
        expanded.addAll(
          await _handleFolder(path, _Condition(addSubfolder, addSelf)),
        );
      } else {
        expanded.addAll(await _getChildren(path, false));
      }
    }
  }
  if (expanded.isEmpty) return;
  final List<String> effective = filterPaths(
    expanded,
    keepLnk: StorageService.getBoolDefault(AppKeys.keepLnk),
  );
  if (effective.isEmpty) return;
  container.read(scanProvider.notifier).start(effective, added: added);
}

/// 「选择文件夹」按钮：选一个目录，按当前的「添加文件夹 / 含子文件夹 / 包含自身」
/// 设置把它（或它下面的条目）加进来。
///
/// 和拖入走同一条路：先按追加开关决定清不清列表，再交给扫描。
Future<void> pickerFolders(WidgetRef ref) async {
  final String? folder = await pickFolder();
  if (folder == null || folder.isEmpty) return;
  await clearList(ref);
  final bool addFolder = ref.read(isAddFolderProvider);
  final bool addSubfolder = ref.read(isAddSubfolderProvider);
  final bool addSelf = StorageService.getBoolDefault(AppKeys.addSelf);
  final List<String> paths = addFolder
      ? await _handleFolder(folder, _Condition(addSubfolder, addSelf))
      : await _getChildren(folder, false);
  getFileInfo(ref, paths, added: 1);
}

Future<void> dropFiles(DropDetails details, WidgetRef ref) async {
  List<DropItem> items = details.items;
  if (items.isEmpty) return;
  await clearList(ref);
  bool isAddFolder = ref.read(isAddFolderProvider);
  bool isAddSubfolder = ref.read(isAddSubfolderProvider);
  bool isAddSelf = StorageService.getBoolDefault(AppKeys.addSelf);
  List<String> paths = [];
  // 用户添加的条目数：文件夹只算 1 个，不管它展开出多少子文件。
  int added = 0;
  for (DropItem item in items) {
    if (item is DropDirectoryItem) {
      String? folderPath = item.localPath;
      if (folderPath == null) continue;
      added++;
      if (isAddFolder) {
        _Condition condition = _Condition(isAddSubfolder, isAddSelf);
        paths.addAll(await _handleFolder(folderPath, condition));
      } else {
        paths.addAll(await _getChildren(folderPath, false));
      }
    } else if (item is DropFileItem) {
      String? filePath = item.localPath;
      if (filePath == null) continue;
      added++;
      paths.add(filePath);
    }
  }
  getFileInfo(ref, paths, added: added);
}

Future<List<String>> _handleFolder(String? folder, _Condition condition) async {
  if (folder == null) return [];
  if (!condition.addSubfolder) return [folder];
  List<String> paths = [];
  if (condition.addSelf) paths.add(folder);
  paths.addAll(await _getChildren(folder, true));
  return paths;
}

Future<List<String>> _getChildren(String folder, bool addFolder) async {
  List<String> paths = [];
  Directory directory = Directory(folder);
  await for (FileSystemEntity entity in directory.list(recursive: true)) {
    if (addFolder && entity is Directory) {
      paths.add(entity.path);
    }
    if (!addFolder && entity is File) {
      paths.add(entity.path);
    }
  }
  return paths;
}
