import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/organize.dart';
import 'package:once_power/core/rename.dart';
import 'package:once_power/core/upload.dart'
    show pickerFiles, pickerFolders;
import 'package:once_power/widget/base/button.dart';
import 'package:once_power/widget/base/text.dart';

/// 两个功能页共用的底部那一行：添加、选文件夹、右下角的应用按钮。
///
/// 应用按钮按 [isOrganize] 分流：整理页点它是「整理」（搬文件），其它页是
/// 「应用」（改名字）。两者都是长任务，进度和结果都走通知卡。
class PickerGroup extends ConsumerWidget {
  const PickerGroup({super.key, this.isOrganize = false, this.onApply});

  final bool isOrganize;

  /// 日期页走「修改文件日期」，不是重命名 / 整理；传了就替换默认行为。
  final void Function()? onApply;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const .symmetric(horizontal: AppNumber.padding),
      child: Row(
        children: [
          EasyButton(
            label: context.tr(AppL10n.addFile),
            onPressed: () => pickerFiles(ref),
          ),
          const SizedBox(width: AppNumber.paddingSmall),
          EasyButton(
            label: context.tr(AppL10n.selectFolder),
            onPressed: () => pickerFolders(ref),
          ),
          const Spacer(),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              enabledMouseCursor: SystemMouseCursors.click,
            ),
            onPressed: onApply ?? () => isOrganize ? organize(ref) : rename(ref),
            child: BaseText(
              context.tr(isOrganize ? AppL10n.applyOrganize : AppL10n.apply),
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
