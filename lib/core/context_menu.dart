import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_context_menu/flutter_context_menu.dart';
import 'package:flutter_multi_select_reorder/flutter_multi_select_reorder.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/core/dialog.dart';
import 'package:once_power/core/group.dart';
import 'package:once_power/enmu/context_menu.dart';
import 'package:once_power/enmu/date.dart';
import 'package:once_power/enmu/rule.dart';
import 'package:once_power/model/date.dart';
import 'package:once_power/model/rule.dart';
import 'package:once_power/provider/controller.dart';
import 'package:once_power/provider/date.dart';
import 'package:once_power/provider/input.dart';
import 'package:once_power/provider/organize.dart';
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
    items: ContextMenuService.items(context, ref, file),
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
    case 'path':
      ref.read(targetFolderProvider.notifier).update(file.folder);
      break;
    case 'allDate':
      fillFileDate(ref, file);
      break;
    case 'created':
      fillFileDate(ref, file, DateType.created);
      break;
    case 'modified':
      fillFileDate(ref, file, DateType.modified);
      break;
    case 'accessed':
      fillFileDate(ref, file, DateType.accessed);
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
      showGroupEditView(ref.context, selectedFileIds(ref, file));
      break;
    case 'conditionsGroup':
      showRuleGroupView(ref.context, file);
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
      // 组名是用户起的，只能加前缀放在 default 里按前缀认；固定的那几项
      // 都不带冒号，不会撞上。
      if (value.startsWith(groupDeletePrefix)) {
        await deleteGroup(ref, value.substring(groupDeletePrefix.length));
      } else if (value.startsWith(groupMenuPrefix)) {
        setFilesGroup(
          ref,
          selectedFileIds(ref, file),
          value.substring(groupMenuPrefix.length),
        );
      } else if (value.startsWith(autoGroupPrefix)) {
        await autoGroup(
          ref,
          AutoGroupType.values.byName(value.substring(autoGroupPrefix.length)),
        );
      }
      break;
  }
}

/// 自动分组：按日期的那种要先弹窗拿选项。
Future<void> autoGroup(WidgetRef ref, AutoGroupType type) async {
  if (type != AutoGroupType.date) {
    autoGroupFiles(ref, type);
    return;
  }
  final DateGroupInfo? info = await showAutoGroupView(ref.context);
  if (info == null) return;
  autoGroupFiles(ref, type, date: info);
}

/// 右键「日期」子菜单：把这个文件自己的时间填进日期页的输入框。
///
/// [type] 为 null 表示三项全填。只改输入框的文本，不动三项的勾选开关 ——
/// 勾选表示「应用时要不要改这一项」，交给用户在日期页决定。
void fillFileDate(WidgetRef ref, FileInfo file, [DateType? type]) {
  final DateProperty property = ref.read(fileDatePropertyProvider);
  DateProperty next = property;
  if (type == null || type == DateType.created) {
    next = next.copyWith(createdDate: _dateText(file.created?.toInt()));
  }
  if (type == null || type == DateType.modified) {
    next = next.copyWith(modifiedDate: _dateText(file.modified?.toInt()));
  }
  if (type == null || type == DateType.accessed) {
    next = next.copyWith(accessedDate: _dateText(file.accessed?.toInt()));
  }
  ref.read(fileDatePropertyProvider.notifier).update(next);
}

/// 和输入框自己的格式保持一致（`DateTime.toString()`），取不到日期时填空串，
/// 空串在应用时表示「不动这一项」。
String _dateText(int? milliseconds) => milliseconds == null
    ? ''
    : DateTime.fromMillisecondsSinceEpoch(milliseconds).toString();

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
