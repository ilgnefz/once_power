import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/icon.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/core/file_dialog.dart';
import 'package:once_power/provider/input.dart';
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/widget/action/input.dart';
import 'package:once_power/widget/action/item.dart';

class SuffixInput extends ConsumerWidget {
  const SuffixInput({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ActionItem(
      label: context.tr(AppL10n.suffix),
      tip: context.tr(AppL10n.suffixCircle),
      icon: AppIcons.cycle,
      checked: ref.watch(isCycleSuffixProvider),
      onIconPressed: ref.read(isCycleSuffixProvider.notifier).toggle,
      child: EasyInput(
        hintText: context.tr(AppL10n.suffixHint),
        value: ref.watch(suffixProvider),
        onChanged: ref.read(suffixProvider.notifier).update,
        suffixIcon: AppIcons.fileUp,
        suffixTip: context.tr(AppL10n.upload),
        // 选一个 txt，把内容填进后缀输入框。
        onSuffixPressed: () async {
          final String? path = await pickFile(extensions: const ['txt']);
          if (path == null) return;
          final String text = (await File(path).readAsString()).trim();
          ref.read(suffixProvider.notifier).update(text);
        },
      ),
    );
  }
}
