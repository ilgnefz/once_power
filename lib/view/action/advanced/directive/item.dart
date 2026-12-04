import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/dialog.dart';
import 'package:once_power/enmu/advance.dart';
import 'package:once_power/model/advance.dart';
import 'package:once_power/provider/advance.dart';
import 'package:once_power/src/rust/api/simple.dart';
import 'package:once_power/widget/action/dynamic_button.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:once_power/widget/base/text.dart';

import 'add.dart';
import 'delete.dart';
import 'replace.dart';

/// 一条菜单：`删除/添加/替换` + 一句描述 + 悬停才出现的操作按钮。
class DirectiveItem extends ConsumerStatefulWidget {
  const DirectiveItem({super.key, required this.menu});

  final AdvanceMenuModel menu;

  @override
  ConsumerState<DirectiveItem> createState() => _DirectiveItemState();
}

class _DirectiveItemState extends ConsumerState<DirectiveItem> {
  bool isHover = false;

  @override
  Widget build(BuildContext context) {
    final AdvanceMenuModel menu = widget.menu;
    final AdvanceMenuList menus = ref.read(advanceMenuListProvider.notifier);
    // 取消勾选的条目整行（含动词）走灰色，和「不生效」这个状态一致。
    final Color color = menu.checked ? menu.type.color : Colors.grey;

    return MouseRegion(
      onEnter: (_) => setState(() => isHover = true),
      onExit: (_) => setState(() => isHover = false),
      cursor: SystemMouseCursors.click,
      child: Container(
        height: AppNumber.widgetHeight,
        padding: .only(
          left: AppNumber.spaceMedium,
          right: AppNumber.paddingSmall,
        ),
        child: Row(
          children: [
            BaseText(menu.type.label, color: color, fontWeight: .w500),
            const SizedBox(width: AppNumber.spaceMedium),
            // 描述区吃掉剩余宽度，太长就省略；卡片内部按类型自己拼句子。
            Expanded(child: _description(menu)),
            const SizedBox(width: AppNumber.spaceSmall),
            DynamicButton(
              isHover: isHover,
              icon: menu.checked
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              onPressed: () {
                menus.toggle(menu.id);
                // 少跑一条规则结果就变了，不再等于原来那套预设。
                _clearPreset();
              },
            ),
            const SizedBox(width: AppNumber.spaceSmall),
            DynamicButton(
              isHover: isHover,
              icon: Icons.copy_all_rounded,
              // 复制出一条新菜单（追加到末尾），再自己拖到想要的位置。
              onPressed: () {
                menus.add(menu.copyWith(id: generateId()));
                _clearPreset();
              },
            ),
            const SizedBox(width: AppNumber.spaceSmall),
            DynamicButton(
              isHover: isHover,
              icon: Icons.edit_note_rounded,
              onPressed: () => showAdvanceEditView(context, menu),
            ),
            const SizedBox(width: AppNumber.spaceSmall),
            // 删除常驻：这是最常用的操作，不该先悬停才找得到。
            ClickIcon(
              icon: Icons.close_rounded,
              size: 20,
              iconSize: 16,
              color: Colors.grey,
              onPressed: () {
                menus.remove(menu.id);
                _clearPreset();
              },
            ),
          ],
        ),
      ),
    );
  }

  /// 增删条目后就跑不回原来那套预设了，标题里的名字跟着撤掉。
  void _clearPreset() => ref.read(currentPresetNameProvider.notifier).clear();

  /// sealed 模型直接按类型分发，不用再 `as` 强转。
  Widget _description(AdvanceMenuModel menu) => switch (menu) {
    final AdvanceMenuDelete m => DeleteCard(menu: m),
    final AdvanceMenuAdd m => AddCard(menu: m),
    final AdvanceMenuReplace m => ReplaceCard(menu: m),
  };
}
