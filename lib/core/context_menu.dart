import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_context_menu/flutter_context_menu.dart';
import 'package:flutter_multi_select_reorder/flutter_multi_select_reorder.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/enmu/move.dart';
import 'package:once_power/enmu/same.dart';
import 'package:once_power/provider/controller.dart';
import 'package:once_power/provider/input.dart';
import 'package:once_power/service/context_menu.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:path/path.dart' as path;

import 'move.dart';
import 'notification.dart';
import 'select.dart';
import 'stash.dart';

void showRightContextMenu(
  BuildContext context,
  WidgetRef ref,
  Offset globalPosition,
  int index,
  List<FileInfo> files,
) {
  Color primaryColor = Theme.of(context).colorScheme.primary;
  final FileInfo file = files[index];
  // 右键落在没选中的条目上，就把选中换成它自己 —— 与系统文件管理器一致，
  // 菜单里的批量动作（移动 / 勾选 / 删除）才有明确目标。
  // 右键已选中的条目则保留整批：多选之后本来就是想批量操作的。
  final MultiSelectController selection = ref.read(selectionControllerProvider);
  if (!selection.selectedIds.contains(file.id)) {
    selection.setIds(<Object>[file.id]);
  }
  showContextMenu<String>(
    context,
    position: globalPosition,
    items: ContextMenuService.items(ref, file, primaryColor),
    style: ContextMenuService.style(context),
    onSelected: (String value) => onSelectedFileMenu(ref, value, file),
  );
}

Future<void> onSelectedFileMenu(
  WidgetRef ref,
  String value,
  FileInfo file,
) async {
  switch (value) {
    case 'open':
      await openFile(file.path);
      break;
    case 'match':
      ref.read(matchProvider.notifier).update(file.name);
      break;
    case 'modify':
      ref.read(modifyProvider.notifier).update(file.name);
      break;
    case 'allDate':
      print('allDate ${file.name}');
      break;
    case 'created':
      print('created ${file.name}');
      break;
    case 'modified':
      print('modified ${file.name}');
      break;
    case 'accessed':
      print('accessed ${file.name}');
      break;
    case 'toFirst':
      moveFilesTo(ref, selectedFileIds(ref, file), MovePosition.first);
      break;
    case 'toMiddle':
      moveFilesTo(ref, selectedFileIds(ref, file), MovePosition.middle);
      break;
    case 'toLast':
      moveFilesTo(ref, selectedFileIds(ref, file), MovePosition.last);
      break;
    case 'stash':
      stashFiles(ref, selectedFileIds(ref, file));
      break;
    case 'toFront':
      restoreStash(ref, file, behind: false);
      break;
    case 'toBehind':
      restoreStash(ref, file, behind: true);
      break;
    case 'editGroup':
      print('editGroup ${file.name}');
      break;
    case 'conditionsGroup':
      print('conditionsGroup ${file.name}');
      break;
    case 'autoGroup':
      print('autoGroup ${file.name}');
      break;
    case 'checked':
      checkFiles(ref, selectedFileIds(ref, file), true);
      break;
    case 'uncheck':
      checkFiles(ref, selectedFileIds(ref, file), false);
      break;
    case 'selectedType':
      selectSameAs(ref, file, SameField.type);
      break;
    case 'selectedPath':
      selectSameAs(ref, file, SameField.folder);
      break;
    case 'selectedGroup':
      selectSameAs(ref, file, SameField.group);
      break;
    case 'remove':
      removeFiles(ref, selectedFileIds(ref, file));
      break;
    case 'removeType':
      removeSameAs(ref, file, SameField.type);
      break;
    case 'removePath':
      removeSameAs(ref, file, SameField.folder);
      break;
    case 'removeGroup':
      removeSameAs(ref, file, SameField.group);
      break;
    default:
      break;
  }
}

Future<void> openFile(String filePath) async {
  try {
    FileSystemEntityType entityType = await FileSystemEntity.type(filePath);
    if (entityType == FileSystemEntityType.notFound) {
      return showOpenErrorNotification(tr(AppL10n.dialogFileNotExist));
    }

    if (Platform.isWindows) {
      await Process.run('explorer.exe', ['/select,', filePath]);
    } else if (Platform.isMacOS) {
      await Process.start('open', ['-R', filePath]);
    } else {
      await Process.start('xdg-open', [path.dirname(filePath)]);
    }
  } catch (e) {
    debugPrint('打开文件位置失败: $e');
    showOpenErrorNotification(e.toString());
  }
}
