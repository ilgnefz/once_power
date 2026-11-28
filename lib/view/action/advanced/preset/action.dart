import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/dialog.dart';
import 'package:once_power/core/notification.dart';
import 'package:once_power/model/advance.dart';
import 'package:once_power/provider/advance.dart';
import 'package:once_power/widget/action/preset_button.dart';

class PresetAction extends ConsumerWidget {
  const PresetAction({super.key, this.dismiss});

  /// 打开对话框前收起气泡，避免浮层盖在新弹窗上。
  final void Function()? dismiss;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        PresetButtonItem(
          width: AppNumber.presetWidth / 2,
          label: context.tr(AppL10n.presetImport),
          onTap: () {
            dismiss?.call();
            showPresetImportView(context);
          },
        ),
        PresetButtonItem(
          width: AppNumber.presetWidth / 2,
          label: context.tr(AppL10n.presetExport),
          onTap: () {
            final List<AdvancePreset> presets = ref.read(
              advancePresetListProvider,
            );
            // 没有预设时导出没有意义，直接提示，不开空对话框。
            if (presets.isEmpty) {
              showInfoNotification(
                context.tr(AppL10n.presetNone),
                context.tr(AppL10n.presetExportDesc),
              );
              return;
            }
            dismiss?.call();
            showPresetExportView(context);
          },
        ),
      ],
    );
  }
}
