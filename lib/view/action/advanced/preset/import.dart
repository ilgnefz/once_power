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
import 'package:once_power/widget/base/dialog.dart';
import 'package:once_power/widget/base/text.dart';

/// 导入预设：把对方发来的那段文本粘进来。
///
/// 边输边解析，下面实时显示「识别到几个预设」或者「为什么不是有效预设」，
/// 用户不用等点了导入才知道格式不对。
/// 除了粘贴，还能从 txt 文件导入：读出来先过一遍 [PresetCodec.decode]，
/// 合规才填进输入框（复用同一套实时识别 / 合并逻辑），不合规当场提示。
class PresetImportView extends ConsumerStatefulWidget {
  const PresetImportView({super.key});

  @override
  ConsumerState<PresetImportView> createState() => _PresetImportViewState();
}

class _PresetImportViewState extends ConsumerState<PresetImportView> {
  final TextEditingController controller = TextEditingController();

  /// null 表示还没输入；否则是最近一次解析的结果。
  PresetDecode? decoded;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void _parse() {
    final String text = controller.text.trim();
    setState(() {
      decoded = text.isEmpty ? null : PresetCodec.decode(text);
    });
  }

  Future<void> _paste() async {
    final ClipboardData? data = await Clipboard.getData(Clipboard.kTextPlain);
    final String text = data?.text ?? '';
    if (text.isEmpty) return;
    controller.text = text;
    _parse();
  }

  /// 从 txt 文件导入：读出来先验证是不是合规预设，合规则填入输入框。
  ///
  /// 这里先 decode 一次是为了「读进来就知道对不对」——不合规直接提示，
  /// 不把一段无效文本塞进输入框让用户困惑；_save 时还会再 decode 一次。
  Future<void> _importTxt() async {
    final String? path = await pickFile(extensions: const <String>['txt']);
    if (path == null) return; // 取消
    final String text;
    try {
      text = await File(path).readAsString();
    } catch (e) {
      showPresetImportTxtErrorNotification('$e');
      return;
    }
    if (!mounted) return;
    final PresetDecode result = PresetCodec.decode(text);
    if (!result.ok) {
      showPresetImportErrorNotification(_errorText(context, result));
      return;
    }
    controller.text = text;
    _parse();
  }

  @override
  Widget build(BuildContext context) {
    return EasyDialog(
      title: context.tr(AppL10n.presetImport),
      padding: const EdgeInsets.symmetric(horizontal: AppNumber.padding),
      saveLabel: context.tr(AppL10n.presetImport),
      // 解析失败时要留在弹窗里，不能关。
      autoPop: false,
      onSave: _save,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppNumber.spaceMedium,
        children: [
          EasyTextArea(
            controller: controller,
            hintText: context.tr(AppL10n.presetImportHint),
            onChanged: (String _) => _parse(),
          ),
          Row(
            spacing: AppNumber.spaceSmall,
            children: [
              TextButton(
                onPressed: _paste,
                child: Text(context.tr(AppL10n.presetPaste)),
              ),
              TextButton(
                onPressed: _importTxt,
                child: Text(context.tr(AppL10n.presetImportTxt)),
              ),
              TextButton(
                onPressed: controller.text.isEmpty
                    ? null
                    : () {
                        controller.clear();
                        _parse();
                      },
                child: Text(context.tr(AppL10n.presetClear)),
              ),
              SizedBox(width: 64.0),
              // 不能用 Spacer + Flexible：两者都是 flex: 1，剩余空间会被对半
              // 分掉，状态文字只能落在四分之三处，看着像「没靠右」。这里让
              // 状态独占剩余宽度，再靠右对齐。
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _status(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _status(BuildContext context) {
    final PresetDecode? result = decoded;
    if (result == null) return const SizedBox.shrink();
    if (result.ok) {
      return BaseText(
        context.tr(
          AppL10n.presetRecognized,
          namedArgs: {
            'count': '${result.presets.length}',
            'names': _names(result.presets),
          },
        ),
        fontSize: 12,
        color: Colors.green,
        maxLines: 2,
        // 长提示会把这块宽度占满，不加 textAlign 的话换行后的每一行都从左
        // 边起，看着就不像是靠右的。
        textAlign: .right,
      );
    }
    return BaseText(
      _errorText(context, result),
      fontSize: 12,
      color: Colors.red,
      maxLines: 2,
      textAlign: .right,
    );
  }

  String _names(List<AdvancePreset> presets) {
    const int limit = 3;
    final List<String> names = [
      for (final AdvancePreset preset in presets) preset.name,
    ];
    if (names.length <= limit) return names.join('、');
    return '${names.take(limit).join('、')}…';
  }

  String _errorText(BuildContext context, PresetDecode result) {
    return switch (result.error!) {
      PresetError.empty => context.tr(AppL10n.presetErrorEmpty),
      PresetError.notPreset => context.tr(AppL10n.presetErrorNot),
      PresetError.version => context.tr(
        AppL10n.presetErrorVersion,
        namedArgs: {'version': '${result.version}'},
      ),
      PresetError.broken => context.tr(AppL10n.presetErrorBroken),
      PresetError.none => context.tr(AppL10n.presetErrorNone),
    };
  }

  void _save() {
    final PresetDecode result = PresetCodec.decode(controller.text);
    if (!result.ok) {
      showPresetImportErrorNotification(_errorText(context, result));
      return;
    }

    final PresetMerge merge = mergePresets(
      ref.read(advancePresetListProvider),
      result.presets,
    );
    if (merge.added == 0) {
      showPresetAllDuplicateNotification();
      return;
    }
    ref.read(advancePresetListProvider.notifier).save(merge.presets);
    showPresetImportedNotification(added: merge.added, skipped: merge.skipped);
    Navigator.of(context).pop();
  }
}
