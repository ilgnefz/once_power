import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_context_menu/flutter_context_menu.dart';
import 'package:flutter_multi_select_reorder/flutter_multi_select_reorder.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/core/dialog.dart';
import 'package:once_power/core/group.dart';
import 'package:once_power/model/advance.dart';
import 'package:once_power/provider/advance.dart';
import 'package:once_power/service/context_menu.dart';

/// 高级菜单条目的右键菜单。
///
/// 和文件列表那套一致：右键落在没选中的条目上先把它选起来，落在已选中的
/// 条目上保留整批 —— 菜单里的切换 / 设组 / 移出本来就是批量操作。
///
/// 选中态的真值在 [MultiSelectController] 里（按点选顺序），这里只读不写，
/// 免得出现两份选中数据。
void showDirectiveMenu(
  BuildContext context,
  WidgetRef ref,
  MultiSelectController selection,
  Offset position,
  AdvanceMenuModel menu,
) {
  if (!selection.selectedIds.contains(menu.id)) {
    selection.setIds(<Object>[menu.id]);
  }
  final List<AdvanceMenuModel> allMenus = ref.read(advanceMenuListProvider);
  final List<AdvanceMenuModel> picked = <AdvanceMenuModel>[
    for (final AdvanceMenuModel m in allMenus)
      if (selection.selectedIds.contains(m.id)) m,
  ];
  final Color primaryColor = Theme.of(context).colorScheme.primary;
  // 弱化色：不是当前组的那些用它，一眼能看出这批菜单现在挂在哪个组。
  final Color mutedColor = Theme.of(context).colorScheme.onSurfaceVariant;
  final List<String> groups = <String>[advanceAllGroup, ...loadGroups()];

  showContextMenu<String>(
    context,
    position: position,
    // 菜单条目的宽度比文件列表那份窄一点：最长的一句是「切换状态」。
    style: ContextMenuService.style(context).copyWith(width: 128),
    items: <ContextMenuItem<String>>[
      ContextMenuItem<String>('toggle', label: tr(AppL10n.menuToggle)),
      ContextMenuItem<String>.submenu(
        tr(AppL10n.menuGroup),
        width: 120.0,
        children: <ContextMenuItem<String>>[
          // 编辑组：只管组名的增删，不动这批菜单归到哪个组 —— 改组走下面
          // 列出来的组名，和文件列表的「编辑组」是同一个弹窗。
          ContextMenuItem<String>(
            'editGroup',
            label: tr(AppL10n.menuEdit),
            color: primaryColor,
          ),
          for (final String group in groups)
            ContextMenuItem<String>(
              '$groupMenuPrefix$group',
              label: group == advanceAllGroup ? tr(AppL10n.all) : group,
              color: menu.group == group ? primaryColor : mutedColor,
            ),
        ],
      ),
      ContextMenuItem<String>.divider(),
      ContextMenuItem<String>(
        'remove',
        label: tr(AppL10n.menuRemove),
        danger: true,
      ),
    ],
    onSelected: (String value) => onSelectedDirectiveMenu(ref, value, picked),
  );
}

void onSelectedDirectiveMenu(
  WidgetRef ref,
  String value,
  List<AdvanceMenuModel> picked,
) {
  final AdvanceMenuList menus = ref.read(advanceMenuListProvider.notifier);
  final List<String> ids = <String>[
    for (final AdvanceMenuModel m in picked) m.id,
  ];
  switch (value) {
    case 'toggle':
      menus.toggleMany(ids);
      clearDirectivePreset(ref);
      break;
    case 'editGroup':
      // 只要管理组名，不涉及具体文件 / 菜单，所以不带 ids。
      showGroupEditView(ref.context);
      break;
    case 'remove':
      menus.removeMany(ids);
      clearDirectivePreset(ref);
      break;
    default:
      // 组名是用户起的，只能加前缀认；固定项都不带冒号，不会撞上。
      if (value.startsWith(groupMenuPrefix)) {
        menus.setGroupMany(ids, value.substring(groupMenuPrefix.length));
        clearDirectivePreset(ref);
      }
      break;
  }
}

/// 增删 / 切换 / 改组之后就跑不回原来那套预设了，标题里的名字跟着撤掉。
void clearDirectivePreset(WidgetRef ref) =>
    ref.read(currentPresetNameProvider.notifier).clear();
