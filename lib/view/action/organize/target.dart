import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/icon.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/folder_picker.dart';
import 'package:once_power/provider/organize.dart';
import 'package:once_power/widget/action/input.dart';

/// 整理的目标文件夹（普通模式和日期分类的根目录都读它）。
///
/// 手输和「选文件夹」写的是同一个 provider，值同时落存档：切到别的功能页再
/// 回来，输入框里还是上次那个路径。
class TargetInput extends ConsumerWidget {
  const TargetInput({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const .symmetric(horizontal: AppNumber.padding),
      child: EasyInput(
        hintText: context.tr(AppL10n.target),
        value: ref.watch(targetFolderProvider),
        onChanged: ref.read(targetFolderProvider.notifier).update,
        suffixIcon: AppIcons.folder,
        onSuffixPressed: () async {
          final String? folder = await pickFolder();
          if (folder == null || folder.isEmpty) return;
          ref.read(targetFolderProvider.notifier).update(folder);
        },
      ),
    );
  }
}
