import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_context_menu/flutter_context_menu.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/config/theme/theme.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/group.dart';
import 'package:once_power/core/select.dart';
import 'package:once_power/enmu/app.dart';
import 'package:once_power/enmu/rule.dart';
import 'package:once_power/provider/list.dart';
import 'package:once_power/provider/switch.dart';
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/src/rust/api/model.dart';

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
    BuildContext context,
    WidgetRef ref,
    FileInfo file,
  ) {
    final Color primaryColor = Theme.of(context).colorScheme.primary;
    // 弱化色：组名里没被选中的那些用它，和当前组（主题色）拉开区别。
    final Color mutedColor = Theme.of(context).colorScheme.onSurfaceVariant;
    // 暂存区是临时剪贴板：空着时给「暂存」，有东西时给「取出」。
    // 两者不会同时出现 —— 菜单上并排两个语义相反的入口，很容易点错。
    final bool hasStash = ref.read(stashListProvider).isNotEmpty;
    final List<String> groups = loadGroups();
    final List<String> selected = selectedFileIds(ref, file);
    FunctionMode mode = ref.read(currentModeProvider);
    bool isCSV = ref.read(isCSVModeProvider);
    bool isTV = ref.read(isTVModeProvider);
    bool isDate = ref.read(isDateModeProvider);
    bool isExtra = isCSV || isTV || isDate;
    return <ContextMenuItem<String>>[
      ContextMenuItem<String>.header(file.name),
      ContextMenuItem<String>('open', label: tr(AppL10n.menuLocal)),
      if ((mode.isReplace || mode.isKeep) && !isExtra)
        ContextMenuItem<String>('match', label: tr(AppL10n.menuMatch)),
      if ((mode.isReplace || mode.isKeep) && !isExtra)
        ContextMenuItem<String>('modify', label: tr(AppL10n.menuModify)),
      if (mode.isOrganize && !isExtra)
        ContextMenuItem<String>('path', label: tr(AppL10n.menuPath)),
      if (isDate)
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
          ContextMenuItem<String>('toFirst', label: tr(AppL10n.menuFirst)),
          ContextMenuItem<String>('toMiddle', label: tr(AppL10n.menuMiddle)),
          ContextMenuItem<String>('toLast', label: tr(AppL10n.menuLast)),
        ],
      ),
      if (!hasStash)
        ContextMenuItem<String>('stash', label: tr(AppL10n.menuStash))
      else
        ContextMenuItem<String>.submenu(
          tr(AppL10n.menuRestore),
          width: 96.0,
          children: <ContextMenuItem<String>>[
            ContextMenuItem<String>('toFront', label: tr(AppL10n.menuFront)),
            ContextMenuItem<String>('toBehind', label: tr(AppL10n.menuBehind)),
          ],
        ),
      if ((mode.isAdvanced || mode.isOrganize) && !isExtra)
        ContextMenuItem<String>.submenu(
          tr(AppL10n.menuGroup),
          width: 120.0,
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
            ContextMenuItem<String>.submenu(
              tr(AppL10n.menuAutoGroup),
              color: primaryColor,
              width: 96.0,
              children: <ContextMenuItem<String>>[
                for (final AutoGroupType type in AutoGroupType.values)
                  ContextMenuItem<String>(
                    '$autoGroupPrefix${type.name}',
                    label: type.label,
                  ),
              ],
            ),
            // 已有组直接列出来，展开后是「设到 / 退出这个组」和「删除这个组」。
            // 当前的组用主题色、其余用弱化色 —— 组多了之后光看名字分不出哪个
            // 是这条文件现在所在的组。
            for (final String group in groups)
              _groupItem(ref, group, selected, primaryColor, mutedColor),
          ],
        ),
      ContextMenuItem<String>.divider(),
      ContextMenuItem<String>(
        file.checked ? 'uncheck' : 'checked',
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

  /// 一个已有组：组名本身是二级菜单的父项，里面才是动作。
  ///
  /// 选中状态交给颜色表达，文案跟着「点下去会发生什么」变 —— 整批都在这个组
  /// 里时写「取消此组」，否则写「设为此组」，和 [setFilesGroup] 的 toggle 一致。
  static ContextMenuItem<String> _groupItem(
    WidgetRef ref,
    String group,
    List<String> selected,
    Color primaryColor,
    Color mutedColor,
  ) {
    final bool current = allInGroup(ref, selected, group);
    return ContextMenuItem<String>.submenu(
      group,
      width: 96.0,
      color: current ? primaryColor : mutedColor,
      children: <ContextMenuItem<String>>[
        ContextMenuItem<String>(
          '$groupMenuPrefix$group',
          label: tr(current ? AppL10n.menuGroupUnset : AppL10n.menuGroupSet),
        ),
        ContextMenuItem<String>.divider(),
        ContextMenuItem<String>(
          '$groupDeletePrefix$group',
          label: tr(AppL10n.menuGroupDelete),
          danger: true,
        ),
      ],
    );
  }
}
