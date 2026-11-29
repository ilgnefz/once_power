import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/icon.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/folder_picker.dart';
import 'package:once_power/core/group.dart' show loadGroups;
import 'package:once_power/provider/organize.dart';
import 'package:once_power/widget/action/input.dart';
import 'package:once_power/widget/base/dialog.dart';
import 'package:once_power/widget/base/text.dart';

/// 给每个组填一个目标文件夹。
///
/// 组名来自 [loadGroups]（右键菜单里设过的组）：组挂在文件上，文件夹存在存档
/// 里，所以这里改文件夹不会动到文件本身的分组。
class OrganizeGroupDialog extends ConsumerStatefulWidget {
  const OrganizeGroupDialog({super.key});

  @override
  ConsumerState<OrganizeGroupDialog> createState() =>
      _OrganizeGroupDialogState();
}

class _OrganizeGroupDialogState extends ConsumerState<OrganizeGroupDialog> {
  late final List<String> _groups;
  late final Map<String, String> _folders;

  @override
  void initState() {
    super.initState();
    _groups = loadGroups();
    _folders = Map<String, String>.of(ref.read(groupFoldersProvider));
  }

  @override
  Widget build(BuildContext context) {
    return EasyDialog(
      title: context.tr(AppL10n.groupFolder),
      padding: const .symmetric(horizontal: AppNumber.padding),
      onSave: () =>
          ref.read(groupFoldersProvider.notifier).save(<String, String>{
            // 只写当前还在的组：组被删掉之后，它的文件夹路径留着没用。
            for (final String group in _groups) group: _folders[group] ?? '',
          }),
      child: _groups.isEmpty
          // 一个组都没有时列表是空的，不说一句看起来像弹窗坏了。
          ? BaseText(context.tr(AppL10n.noGroup))
          : SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: AppNumber.spaceMedium,
                children: [for (final String group in _groups) _row(group)],
              ),
            ),
    );
  }

  Widget _row(String group) {
    return Row(
      spacing: AppNumber.spaceSmall,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 120),
          child: BaseText('$group:'),
        ),
        Expanded(
          child: EasyInput(
            key: ValueKey<String>(group),
            hintText: context.tr(AppL10n.target),
            value: _folders[group] ?? '',
            onChanged: (String value) =>
                setState(() => _folders[group] = value),
            suffixIcon: AppIcons.folder,
            onSuffixPressed: () async {
              final String? folder = await pickFolder();
              if (folder == null || folder.isEmpty) return;
              setState(() => _folders[group] = folder);
            },
          ),
        ),
      ],
    );
  }
}
