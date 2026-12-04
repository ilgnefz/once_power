import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/dialog.dart';
import 'package:once_power/core/notification.dart';
import 'package:once_power/model/advance.dart';
import 'package:once_power/provider/advance.dart';
import 'package:once_power/src/rust/api/simple.dart';
import 'package:once_power/widget/base/text.dart';

import 'item.dart';

class PresetList extends ConsumerWidget {
  const PresetList({super.key, this.dismiss});

  /// 打开对话框前收起气泡，避免浮层盖在新弹窗上。
  final void Function()? dismiss;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Localizations.localeOf(context);
    final List<AdvancePreset> presets = ref.watch(advancePresetListProvider);
    if (presets.isEmpty) {
      return SizedBox(
        height: AppNumber.widgetHeight,
        child: Center(
          child: BaseText(
            context.tr(AppL10n.presetNone),
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
      );
    }
    return ConstrainedBox(
      // 弹层没有固定高度，列表自己撑到内容高度，超过半屏再滚。
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.5,
      ),
      child: ListView.builder(
        shrinkWrap: true,
        itemExtent: AppNumber.widgetHeight,
        itemCount: presets.length,
        itemBuilder: (BuildContext context, int index) {
          final AdvancePreset preset = presets[index];
          return PresetItem(
            key: ValueKey<String>(preset.id),
            label: '${index + 1}. ${preset.name}',
            onTap: () => _apply(context, ref, preset),
            onRename: () {
              dismiss?.call();
              showPresetSaveView(context, preset);
            },
            onAppend: () {
              _append(context, ref, preset);
            },
            onRemove: () {
              ref.read(advancePresetListProvider.notifier).remove(preset.id);
              // 删掉的正好是正在用的那一套：标题别留一个已经不在列表里的名字。
              if (ref.read(currentPresetNameProvider) == preset.name) {
                ref.read(currentPresetNameProvider.notifier).clear();
              }
            },
          );
        },
      ),
    );
  }

  /// 套用：整串菜单换成预设里的。
  ///
  /// 这里是「替换」而不是「追加」，因为用户选预设的意思就是「按这套来」；
  /// 想保留现有的用行内的追加按钮。
  void _apply(BuildContext context, WidgetRef ref, AdvancePreset preset) {
    ref.read(advanceMenuListProvider.notifier).setList(<AdvanceMenuModel>[
      for (final AdvanceMenuModel menu in preset.menus) menu.copyWith(),
    ]);
    // 先写列表再记名字：标题读的就是这个值。
    ref.read(currentPresetNameProvider.notifier).update(preset.name);
    showSuccessNotification(
      context.tr(AppL10n.presetApplied, namedArgs: {'name': preset.name}),
      context.tr(
        AppL10n.presetTotal,
        namedArgs: {'count': '${preset.menus.length}'},
      ),
    );
  }

  /// 追加：复制一份接到当前菜单末尾，id 重新生成，免得和已有的撞。
  void _append(BuildContext context, WidgetRef ref, AdvancePreset preset) {
    ref.read(advanceMenuListProvider.notifier).addAll(<AdvanceMenuModel>[
      for (final AdvanceMenuModel menu in preset.menus)
        menu.copyWith(id: generateId()),
    ]);
    // 追加后是「原来那套 + 预设」，不再是预设本身。
    ref.read(currentPresetNameProvider.notifier).clear();
    showSuccessNotification(
      context.tr(
        AppL10n.presetAppended,
        namedArgs: {'count': '${preset.menus.length}'},
      ),
      preset.name,
    );
  }
}
