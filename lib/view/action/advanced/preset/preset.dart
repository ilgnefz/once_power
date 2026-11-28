import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_anchored_overlay/flutter_anchored_overlay.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/dialog.dart';
import 'package:once_power/core/notification.dart';
import 'package:once_power/provider/advance.dart';
import 'package:once_power/widget/action/preset_button.dart';
import 'package:once_power/widget/base/popover.dart';
import 'package:once_power/widget/base/text.dart';

import 'action.dart';
import 'list.dart';

/// 高级模式右上角的预设入口。
///
/// 点名称套用、悬停那行可以改名 / 追加 / 删除；下面三个整行按钮分别是
/// 导入、导出、把当前指令存成预设。
class PresetButton extends ConsumerStatefulWidget {
  const PresetButton({super.key});

  @override
  ConsumerState<PresetButton> createState() => _PresetButtonState();
}

class _PresetButtonState extends ConsumerState<PresetButton> {
  final PopoverController popover = PopoverController();

  @override
  void dispose() {
    popover.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return EasyPopover(
      controller: popover,
      content: Material(
        color: theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(AppNumber.radius),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: AppNumber.presetWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PresetList(dismiss: popover.hide),
              const Divider(height: 1),
              PresetAction(dismiss: popover.hide),
              PresetButtonItem(
                width: AppNumber.presetWidth,
                label: context.tr(AppL10n.presetAdd),
                onTap: () {
                  if (ref.read(advanceMenuListProvider).isEmpty) {
                    showErrorNotification(
                      context.tr(AppL10n.presetMenuEmpty),
                      '',
                    );
                    return;
                  }
                  // 悬停气泡不会随对话框自动收起，先收掉，免得盖在对话框上。
                  popover.hide();
                  showPresetSaveView(context);
                },
              ),
            ],
          ),
        ),
      ),
      child: Container(
        height: AppNumber.widgetHeight,
        alignment: Alignment.center,
        child: BaseText(
          context.tr(AppL10n.preset),
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}
