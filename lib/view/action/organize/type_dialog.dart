import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/icon.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/folder_picker.dart';
import 'package:once_power/enmu/file.dart';
import 'package:once_power/provider/organize.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/widget/action/input.dart';
import 'package:once_power/widget/base/dialog.dart';
import 'package:once_power/widget/base/text.dart';

/// 给每种文件类型填一个目标文件夹。
///
/// 类型的判定在 Rust 扫描时就定好了（[FileInfo.fileType]），这里只负责
/// 「这个类型搬去哪」，所以列表按 [FileType.values] 固定生成，不读文件。
class OrganizeTypeDialog extends ConsumerStatefulWidget {
  const OrganizeTypeDialog({super.key});

  @override
  ConsumerState<OrganizeTypeDialog> createState() => _OrganizeTypeDialogState();
}

class _OrganizeTypeDialogState extends ConsumerState<OrganizeTypeDialog> {
  late final Map<String, String> _folders;

  @override
  void initState() {
    super.initState();
    _folders = Map<String, String>.of(ref.read(typeFoldersProvider));
  }

  @override
  Widget build(BuildContext context) {
    return EasyDialog(
      title: context.tr(AppL10n.typeFolder),
      padding: const .symmetric(horizontal: AppNumber.padding),
      onSave: () => ref.read(typeFoldersProvider.notifier).save(_folders),
      // 七行固定内容：默认只占自己需要的高度，窗口太矮时在内容区里滚。
      // 不套 ScrollView 的话，Column 默认 mainAxisSize.max 会一路撑到
      // EasyDialog 给的上界（窗口高度的 95%），看起来像整屏弹窗。
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppNumber.spaceMedium,
          children: [for (final FileType type in FileType.values) _row(type)],
        ),
      ),
    );
  }

  Widget _row(FileType type) {
    final String key = type.name;
    return Row(
      spacing: AppNumber.spaceSmall,
      children: [
        SizedBox(width: 56, child: BaseText('${type.label}:', textAlign: .end)),
        Expanded(
          child: EasyInput(
            key: ValueKey<String>(key),
            hintText: context.tr(AppL10n.target),
            value: _folders[key] ?? '',
            onChanged: (String value) => setState(() => _folders[key] = value),
            suffixIcon: AppIcons.folder,
            onSuffixPressed: () async {
              final String? folder = await pickFolder();
              if (folder == null || folder.isEmpty) return;
              setState(() => _folders[key] = folder);
            },
          ),
        ),
      ],
    );
  }
}
