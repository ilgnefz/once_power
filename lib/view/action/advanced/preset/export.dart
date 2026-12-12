import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/file_dialog.dart';
import 'package:once_power/core/notification.dart';
import 'package:once_power/core/preset.dart';
import 'package:once_power/model/advance.dart';
import 'package:once_power/provider/advance.dart';
import 'package:once_power/widget/action/textarea.dart';
import 'package:once_power/widget/base/checkbox.dart';
import 'package:once_power/widget/base/dialog.dart';
import 'package:once_power/widget/base/text.dart';

/// 导出预设：勾选后生成一段文本，复制走发给别人。
///
/// 文本是为了「贴到聊天窗口就能用」，不用先传文件。
/// 文本既能复制也能另存为 txt —— 内容就是 [PresetCodec.encode] 的输出，
/// 导出文件不另定格式，导入侧走同一个解码器。
class PresetExportView extends ConsumerStatefulWidget {
  const PresetExportView({super.key});

  @override
  ConsumerState<PresetExportView> createState() => _PresetExportViewState();
}

class _PresetExportViewState extends ConsumerState<PresetExportView> {
  /// 默认全选：多数情况是「把我这些都导出去」。
  late final Set<String> selected = <String>{
    for (final AdvancePreset preset in ref.read(advancePresetListProvider))
      preset.id,
  };

  List<AdvancePreset> _chosen() => <AdvancePreset>[
    for (final AdvancePreset preset in ref.read(advancePresetListProvider))
      if (selected.contains(preset.id)) preset,
  ];

  String _text() {
    final List<AdvancePreset> chosen = _chosen();
    return chosen.isEmpty ? '' : PresetCodec.encode(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final List<AdvancePreset> presets = ref.watch(advancePresetListProvider);
    final List<AdvancePreset> chosen = _chosen();
    final bool all = presets.isNotEmpty && chosen.length == presets.length;
    return EasyDialog(
      title: context.tr(AppL10n.presetExport),
      padding: const EdgeInsets.symmetric(horizontal: AppNumber.padding),
      saveLabel: context.tr(AppL10n.presetCopy),
      // 导出为 txt 文件和「复制」并列，放在左下角，不占确认按钮的位置。
      extraButton: TextButton(
        onPressed: _exportTxt,
        child: Text(context.tr(AppL10n.presetExportTxt)),
      ),
      // 复制完不关窗：可能还想换个组合再复制一次。
      autoPop: false,
      onSave: _copy,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppNumber.spaceMedium,
        children: [
          Row(
            children: [
              EasyCheckbox(
                checked: chosen.isEmpty ? false : (all ? true : null),
                label: context.tr(AppL10n.presetSelectAll),
                onChanged: (bool? value) => setState(() {
                  selected.clear();
                  if (value ?? false) {
                    selected.addAll(presets.map((AdvancePreset e) => e.id));
                  }
                }),
              ),
              const Spacer(),
              BaseText(
                '${chosen.length} / ${presets.length}',
                fontSize: 12,
                color: Colors.grey,
              ),
            ],
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 160),
            child: ListView.builder(
              shrinkWrap: true,
              itemExtent: AppNumber.widgetHeight,
              itemCount: presets.length,
              itemBuilder: (BuildContext context, int index) {
                final AdvancePreset preset = presets[index];
                final bool checked = selected.contains(preset.id);
                return InkWell(
                  mouseCursor: SystemMouseCursors.click,
                  onTap: () => setState(() {
                    if (!selected.remove(preset.id)) selected.add(preset.id);
                  }),
                  // 整行都能点，所以复选框不再自己处理点击：
                  // 否则一次点击会被复选框和整行各算一次，等于没切换。
                  child: IgnorePointer(
                    child: EasyCheckbox(
                      checked: checked,
                      label: preset.name,
                      onChanged: (bool? _) {},
                    ),
                  ),
                );
              },
            ),
          ),
          BaseText(
            context.tr(AppL10n.presetExportDesc),
            fontSize: 12,
            color: Colors.grey,
          ),
          EasySelectableBox(
            text: _text(),
            hintText: context.tr(AppL10n.presetCopyEmpty),
          ),
        ],
      ),
    );
  }

  void _copy() {
    final String text = _text();
    if (text.isEmpty) {
      showPresetCopyEmptyNotification();
      return;
    }
    Clipboard.setData(ClipboardData(text: text));
    showPresetCopiedNotification();
  }

  /// 另存为 txt：内容和「复制」是同一段，选好路径后原样写盘。
  Future<void> _exportTxt() async {
    final String text = _text();
    if (text.isEmpty) {
      showPresetCopyEmptyNotification();
      return;
    }
    final String? path = await saveFile(
      defaultName: 'once_power_preset.txt',
      extensions: const <String>['txt'],
    );
    if (path == null) return; // 取消
    try {
      await File(path).writeAsString(text);
      showPresetExportedNotification(path);
    } catch (e) {
      showPresetExportFailedNotification('$e');
    }
  }
}
