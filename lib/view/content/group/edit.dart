import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/group.dart';
import 'package:once_power/core/notification.dart';
import 'package:once_power/widget/action/input.dart';
import 'package:once_power/widget/base/dialog.dart';

import 'chip.dart';

/// 编辑组：选一个已有的组设给选中项，或者新建一个。
///
/// 组的「增删」都在这里：右键菜单里的组名只负责「设过去」，删组需要先确认
/// 影响面（会清掉用它的文件），放在弹窗里比塞进菜单稳妥。
///
/// [ids] 为空时是「只管组名」模式（高级菜单的右键菜单走这条）：可以新建、
/// 删除组，但不会把组设给任何条目。
class EditGroupDialog extends ConsumerStatefulWidget {
  const EditGroupDialog({super.key, this.ids});

  /// 要设组的条目。右键菜单已经把选中项算好了；为 null 时只管理组名。
  final List<String>? ids;

  @override
  ConsumerState<EditGroupDialog> createState() => _EditGroupDialogState();
}

class _EditGroupDialogState extends ConsumerState<EditGroupDialog> {
  final TextEditingController controller = TextEditingController();
  late List<String> groups = loadGroups();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return EasyDialog(
      title: context.tr(AppL10n.groupEdit),
      padding: const .symmetric(horizontal: AppNumber.padding),
      // 校验没过不能关，用户刚打的字要留着。
      autoPop: false,
      onSave: _save,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppNumber.spaceMedium,
        children: [
          if (groups.isNotEmpty)
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 160),
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: AppNumber.spaceSmall,
                  runSpacing: AppNumber.spaceSmall,
                  children: [
                    for (final String group in groups)
                      GroupChip(label: group, onDelete: () => _delete(group)),
                  ],
                ),
              ),
            ),
          EasyInput(
            hintText: context.tr(AppL10n.groupHint),
            value: controller.text,
            onChanged: (String value) => controller.text = value,
          ),
        ],
      ),
    );
  }

  void _delete(String group) {
    deleteGroup(ref, group);
    setState(() => groups.remove(group));
  }

  void _save() {
    final String name = controller.text.trim();
    if (name.isEmpty) {
      // 只管组名时留空就是「这轮不新建」，直接关；有具体条目在等设组时
      // 才需要提示补内容。
      if (widget.ids == null) {
        Navigator.of(context).pop();
        return;
      }
      showErrorNotification(context.tr(AppL10n.groupEmpty), '');
      return;
    }
    // 「全部」在文件上表示不分组、在菜单里表示不限组，不能再当普通组名。
    if (isReservedGroup(name)) {
      showErrorNotification(context.tr(AppL10n.groupReserved), '');
      return;
    }
    if (!groups.contains(name)) {
      groups.add(name);
      saveGroupName(name);
    }
    final List<String>? ids = widget.ids;
    if (ids != null && ids.isNotEmpty) {
      // 这里是「明确设成这个组」，不套用右键菜单的「再点一次取消」。
      setFilesGroup(ref, ids, name, toggle: false);
    }
    Navigator.of(context).pop();
  }
}
