import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/icon.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/core/dialog.dart';
import 'package:once_power/core/file_dialog.dart';
import 'package:once_power/model/upload.dart';
import 'package:once_power/provider/input.dart';
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/provider/upload.dart';
import 'package:once_power/widget/action/input.dart';
import 'package:once_power/widget/action/item.dart';
import 'package:once_power/widget/action/upload_mark.dart';
import 'package:path/path.dart' as p;

class PrefixInput extends ConsumerWidget {
  const PrefixInput({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final UploadMarkInfo? upload = ref.watch(prefixUploadMarkProvider);
    return ActionItem(
      label: context.tr(AppL10n.prefix),
      tip: context.tr(AppL10n.prefixCircle),
      icon: AppIcons.cycle,
      checked: ref.watch(isCyclePrefixProvider),
      onIconPressed: ref.read(isCyclePrefixProvider.notifier).toggle,
      child: EasyInput(
        hintText: context.tr(AppL10n.prefixHint),
        value: ref.watch(prefixProvider),
        onChanged: ref.read(prefixProvider.notifier).update,
        leading: upload == null
            ? null
            : UploadMarkCard(
                info: upload,
                onTap: () => showUploadTextView(
                  context,
                  upload,
                  onSave: (String content) => ref
                      .read(prefixUploadMarkProvider.notifier)
                      .set(UploadMarkInfo(name: upload.name, content: content)),
                ),
              ),
        // 只挂着文件名时也要有清除入口：× 一次清掉输入框文字和上传的文件；
        // 光标已经在开头时按退格，输入框里没东西可删，那就删上传的文件。
        showClear: upload != null,
        onClear: ref.read(prefixUploadMarkProvider.notifier).clear,
        onBackspaceAtStart: upload == null
            ? null
            : ref.read(prefixUploadMarkProvider.notifier).clear,
        suffixIcon: AppIcons.fileUp,
        suffixTip: context.tr(AppL10n.upload),
        // 选一个 txt：内容按行当前缀用，输入框里只显示文件名（对齐旧版）。
        onSuffixPressed: () async {
          final String? path = await pickFile(extensions: const ['txt']);
          if (path == null) return;
          ref.read(prefixUploadMarkProvider.notifier).set(
            UploadMarkInfo(
              name: p.basename(path),
              content: await File(path).readAsString(),
            ),
          );
        },
      ),
    );
  }
}
