import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_context_menu/flutter_context_menu.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/model/file.dart';
import 'package:once_power/service/context_menu.dart';

void showRightContextMenu(
  BuildContext context,
  WidgetRef ref,
  Offset globalPosition,
  int index,
  List<FileInfo> files,
) {
  Color primaryColor = Theme.of(context).colorScheme.primary;
  final FileInfo file = files[index];
  showContextMenu<String>(
    context,
    position: globalPosition,
    items: ContextMenuService.items(ref, file, primaryColor),
    style: ContextMenuService.style(context),
    onSelected: (String value) => onSelectedFileMenu(value, file),
  );
}

void onSelectedFileMenu(String value, FileInfo file) {
  debugPrint('File menu -- ${file.name} -- $value');
  switch (value) {
    case 'open':
      openFile(file.path);
      break;
    case 'match':
      print('match ${file.name}');
      break;
    case 'modify':
      print('modify ${file.name}');
      break;
    case 'first':
      print('first ${file.name}');
      break;
    case 'middle':
      print('middle ${file.name}');
      break;
    case 'last':
      print('last ${file.name}');
      break;
    case 'stash':
      print('stash ${file.name}');
      break;
    case 'restore':
      print('restore ${file.name}');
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
      print('checked ${file.name}');
      break;
    case 'selectedType':
      print('stash ${file.name}');
      break;
    case 'selectedPath':
      print('restore ${file.name}');
      break;
    case 'remove':
      print('remove ${file.name}');
      break;
    case 'removeType':
      print('removeType ${file.name}');
      break;
    case 'removePath':
      print('removePath ${file.name}');
      break;
    default:
      break;
  }
}

void openFile(String path) {
  debugPrint('openFile $path');
}
