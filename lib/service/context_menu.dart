import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_context_menu/flutter_context_menu.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/config/theme/theme.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/model/file.dart';

class ContextMenuService {
  /// 行内菜单的外观：比空白区域那份宽一点，标题行要放得下文件名。
  static ContextMenuStyle style(BuildContext context) => ContextMenuStyle(
    width: 136.0,
    itemHeight: AppNumber.widgetHeight,
    padding: 4.0,
    itemPadding: 8.0,
    iconGap: 6.0,
    radius: AppNumber.radius,
    reveal: .unfold,
    mouseCursor: SystemMouseCursors.click,
    elevation: 4,
    backgroundColor: context.controlSurface,
    textStyle: Theme.of(context).textTheme.bodySmall,
  );

  /// 行内菜单：标题写上右键的那个文件，动作只作用于它。
  static List<ContextMenuItem<String>> items(
    WidgetRef ref,
    FileInfo file,
    Color primaryColor,
  ) {
    return <ContextMenuItem<String>>[
      ContextMenuItem<String>.header(file.name),
      ContextMenuItem<String>('open', label: tr(AppL10n.menuLocal)),
      ContextMenuItem<String>('match', label: tr(AppL10n.menuMatch)),
      ContextMenuItem<String>('modify', label: tr(AppL10n.menuModify)),
      ContextMenuItem<String>.submenu(
        tr(AppL10n.menuDate),
        children: <ContextMenuItem<String>>[
          ContextMenuItem<String>('allDate', label: tr(AppL10n.menuAll)),
          ContextMenuItem<String>('created', label: tr(AppL10n.created)),
          ContextMenuItem<String>('modified', label: tr(AppL10n.modified)),
          ContextMenuItem<String>('accessed', label: tr(AppL10n.accessed)),
        ],
      ),
      ContextMenuItem<String>.submenu(
        tr(AppL10n.menuMove),
        width: 96.0,
        children: <ContextMenuItem<String>>[
          ContextMenuItem<String>('first', label: tr(AppL10n.menuFirst)),
          ContextMenuItem<String>('middle', label: tr(AppL10n.menuMiddle)),
          ContextMenuItem<String>('last', label: tr(AppL10n.menuLast)),
        ],
      ),
      ContextMenuItem<String>('stash', label: tr(AppL10n.menuStash)),
      ContextMenuItem<String>('restore', label: tr(AppL10n.menuRestore)),
      ContextMenuItem<String>.submenu(
        tr(AppL10n.menuGroup),
        children: <ContextMenuItem<String>>[
          ContextMenuItem<String>(
            'editGroup',
            label: tr(AppL10n.menuEdit),
            color: primaryColor,
          ),
          ContextMenuItem<String>(
            'conditionsGroup',
            label: tr(AppL10n.menuRuleGroup),
            color: primaryColor,
          ),
          ContextMenuItem<String>(
            'autoGroup',
            label: tr(AppL10n.menuAutoGroup),
            color: primaryColor,
          ),
        ],
      ),
      ContextMenuItem<String>.divider(),
      ContextMenuItem<String>(
        'checked',
        label: tr(file.checked ? AppL10n.menuUncheck : AppL10n.menuCheck),
      ),
      ContextMenuItem<String>.submenu(
        tr(AppL10n.menuBatchSelect),
        width: 106.0,
        children: <ContextMenuItem<String>>[
          ContextMenuItem<String>(
            'selectedType',
            label: tr(AppL10n.menuSameType),
          ),
          ContextMenuItem<String>(
            'selectedPath',
            label: tr(AppL10n.menuSameFolder),
          ),
          ContextMenuItem<String>(
            'selectedGroup',
            label: tr(AppL10n.menuSameGroup),
          ),
        ],
      ),
      ContextMenuItem<String>.divider(),
      ContextMenuItem<String>(
        'remove',
        label: tr(AppL10n.menuRemove),
        danger: true,
      ),
      ContextMenuItem<String>.submenu(
        tr(AppL10n.menuBatchRemove),
        danger: true,
        width: 106.0,
        children: <ContextMenuItem<String>>[
          ContextMenuItem<String>(
            'removeType',
            label: tr(AppL10n.menuSameType),
            danger: true,
          ),
          // 更改图标
          ContextMenuItem<String>(
            'removePath',
            label: tr(AppL10n.menuSameFolder),
            danger: true,
          ),
          ContextMenuItem<String>(
            'removeGroup',
            label: tr(AppL10n.menuSameGroup),
            danger: true,
          ),
        ],
      ),
    ];
  }
}
