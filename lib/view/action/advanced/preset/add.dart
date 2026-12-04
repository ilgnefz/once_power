import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/notification.dart';
import 'package:once_power/model/advance.dart';
import 'package:once_power/provider/advance.dart';
import 'package:once_power/src/rust/api/simple.dart';
import 'package:once_power/widget/action/input.dart';
import 'package:once_power/widget/base/dialog.dart';
import 'package:once_power/widget/base/text.dart';

/// 保存当前菜单为预设 / 重命名已有预设。
///
/// 两种模式共用一个弹窗：字段完全一样，只是标题和保存后的结果不同。
class SavePresetView extends ConsumerStatefulWidget {
  const SavePresetView({super.key, this.preset});

  /// 为空是「存成新预设」，非空是「改这条预设的名字」。
  final AdvancePreset? preset;

  @override
  ConsumerState<SavePresetView> createState() => _SavePresetViewState();
}

class _SavePresetViewState extends ConsumerState<SavePresetView> {
  late final TextEditingController controller;

  @override
  void initState() {
    super.initState();
    controller = TextEditingController(text: widget.preset?.name ?? '');
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool rename = widget.preset != null;
    final List<AdvancePreset> presets = ref.watch(advancePresetListProvider);
    final int count = ref.watch(
      advanceMenuListProvider.select(
        (List<AdvanceMenuModel> list) => list.length,
      ),
    );
    return EasyDialog(
      title: context.tr(rename ? AppL10n.presetRename : AppL10n.presetAdd),
      padding: const EdgeInsets.symmetric(horizontal: AppNumber.padding),
      // 名字为空时不能关窗，用户填的内容要留着。
      autoPop: false,
      onSave: _save,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppNumber.spaceMedium,
        children: [
          // 已有名字做成快捷按钮：存新预设时方便直接覆盖旧的，改名时少打字。
          if (presets.isNotEmpty)
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 88),
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: AppNumber.spaceSmall,
                  runSpacing: AppNumber.spaceSmall,
                  children: [
                    for (final AdvancePreset preset in presets)
                      _NameChip(
                        label: preset.name,
                        onTap: () {
                          controller.text = preset.name;
                          setState(() {});
                        },
                      ),
                  ],
                ),
              ),
            ),
          EasyInput(
            hintText: context.tr(AppL10n.presetNameHint),
            value: controller.text,
            onChanged: (String value) => controller.text = value,
          ),
          BaseText(
            rename
                ? context.tr(AppL10n.presetRenameDesc)
                : context.tr(
                    AppL10n.presetSaveDesc,
                    namedArgs: {'count': '$count'},
                  ),
            fontSize: 12,
            color: Colors.grey,
          ),
        ],
      ),
    );
  }

  void _save() {
    final String name = controller.text.trim();
    if (name.isEmpty) {
      showErrorNotification(context.tr(AppL10n.presetNameEmpty), '');
      return;
    }
    final AdvancePresetList notifier = ref.read(
      advancePresetListProvider.notifier,
    );

    if (widget.preset != null) {
      notifier.rename(widget.preset!.id, name);
      // 改的正好是正在用的那一套，标题跟着换新名字。
      if (ref.read(currentPresetNameProvider) == widget.preset!.name) {
        ref.read(currentPresetNameProvider.notifier).update(name);
      }
      showSuccessNotification(
        context.tr(AppL10n.presetSaved, namedArgs: {'name': name}),
        context.tr(AppL10n.presetRenameDesc),
      );
    } else {
      final List<AdvanceMenuModel> menus = ref.read(advanceMenuListProvider);
      if (menus.isEmpty) {
        showErrorNotification(context.tr(AppL10n.presetMenuEmpty), '');
        return;
      }
      // 同名由 provider.add 负责覆盖。
      notifier.add(
        AdvancePreset(
          id: generateId(),
          name: name,
          menus: List<AdvanceMenuModel>.of(menus),
        ),
      );
      showSuccessNotification(
        context.tr(AppL10n.presetSaved, namedArgs: {'name': name}),
        context.tr(
          AppL10n.presetTotal,
          namedArgs: {'count': '${menus.length}'},
        ),
      );
    }
    Navigator.of(context).pop();
  }
}

class _NameChip extends StatelessWidget {
  const _NameChip({required this.label, required this.onTap});

  final String label;
  final void Function() onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.primary.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(AppNumber.radiusSmall),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        mouseCursor: SystemMouseCursors.click,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppNumber.paddingMedium,
            vertical: AppNumber.paddingSmall,
          ),
          child: BaseText(label, fontSize: 12),
        ),
      ),
    );
  }
}
