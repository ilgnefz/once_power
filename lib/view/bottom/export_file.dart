import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/export.dart';
import 'package:once_power/core/file_dialog.dart';
import 'package:once_power/core/notification.dart';
import 'package:once_power/enmu/export.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/widget/action/input.dart';
import 'package:once_power/widget/base/checkbox.dart';
import 'package:once_power/widget/base/dialog.dart';
import 'package:once_power/widget/base/radio.dart';
import 'package:once_power/widget/base/text.dart';

/// 导出文件名弹窗：文件名输入 + CSV/TXT 单选 + 是否带扩展名。
///
/// 内容拼接走 [buildExportContent]，选保存路径走 [saveFile]，落盘走
/// [writeExportFile]（对齐旧版 content/top/export_file.dart）。
class ExportFileView extends ConsumerStatefulWidget {
  const ExportFileView({super.key});

  @override
  ConsumerState<ExportFileView> createState() => _ExportFileViewState();
}

class _ExportFileViewState extends ConsumerState<ExportFileView> {
  late String _fileName = context.tr(AppL10n.exportDefault);
  ExportType _type = ExportType.csv;
  bool _includeExt = false;

  Future<void> _onSave() async {
    final String fileName = '$_fileName.${_type.extension}';
    final String? path = await saveFile(
      defaultName: fileName,
      extensions: <String>[_type.extension],
    );
    if (path == null) {
      // 用户在系统对话框里点了取消，直接收起弹窗，不写盘。
      if (mounted && Navigator.canPop(context)) Navigator.pop(context);
      return;
    }
    final String content = buildExportContent(
      ref.read(fileListProvider),
      includeExt: _includeExt,
    );
    try {
      await writeExportFile(path, content);
      if (mounted && Navigator.canPop(context)) Navigator.pop(context);
    } catch (e) {
      // 写盘失败保留弹窗，用户能改文件名 / 路径再试。
      showPresetExportFailedNotification('$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return EasyDialog(
      title: context.tr(AppL10n.exportTitle),
      saveLabel: context.tr(AppL10n.dialogSave),
      // 保存要走异步的系统另存对话框，关闭时机由 _onSave 自己决定。
      autoPop: false,
      onSave: _onSave,
      child: Padding(
        padding: const .symmetric(horizontal: AppNumber.padding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppNumber.spaceMedium,
          children: [
            EasyInput(
              hintText: context.tr(AppL10n.exportHint),
              value: _fileName,
              onChanged: (String value) => _fileName = value,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                RadioGroup<ExportType>(
                  groupValue: _type,
                  onChanged: (ExportType? value) =>
                      setState(() => _type = value ?? ExportType.csv),
                  child: Row(
                    children: [
                      BaseText('${context.tr(AppL10n.exportType)}:'),
                      const SizedBox(width: AppNumber.spaceSmall),
                      ...ExportType.values.map(
                        (ExportType e) =>
                            EasyRadio<ExportType>(label: e.label, value: e),
                      ),
                    ],
                  ),
                ),
                EasyCheckbox(
                  checked: _includeExt,
                  label: context.tr(AppL10n.exportExt),
                  onChanged: (bool? value) =>
                      setState(() => _includeExt = value ?? false),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
