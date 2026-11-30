import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/export.dart';
import 'package:once_power/enmu/export.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/widget/action/input.dart';
import 'package:once_power/widget/base/checkbox.dart';
import 'package:once_power/widget/base/dialog.dart';
import 'package:once_power/widget/base/radio.dart';
import 'package:once_power/widget/base/text.dart';

/// 导出文件名弹窗：文件名输入 + CSV/TXT 单选 + 是否带扩展名。
///
/// 内容拼接走 [buildExportContent]，落盘走 [writeExportFile]。选保存路径的
/// 功能暂未接入，所以「保存」先只提示，不做写盘 —— 等路径来源定了，在
/// [_onSave] 里拿到路径后调用 [writeExportFile] 即可，其余逻辑无需改。
class ExportFileView extends ConsumerStatefulWidget {
  const ExportFileView({super.key});

  @override
  ConsumerState<ExportFileView> createState() => _ExportFileViewState();
}

class _ExportFileViewState extends ConsumerState<ExportFileView> {
  late String _fileName = context.tr(AppL10n.exportDefault);
  ExportType _type = ExportType.csv;
  bool _includeExt = false;

  void _onSave() {
    // 选路径暂未接入：这里先按当前选项拼好内容。等路径来源定了，改成
    //   final content = buildExportContent(...);
    //   await writeExportFile(path, content);
    // 建议文件名 = ${_fileName}.${_type.extension}（空则用默认名）。
    buildExportContent(ref.read(fileListProvider), includeExt: _includeExt);
  }

  @override
  Widget build(BuildContext context) {
    return EasyDialog(
      title: context.tr(AppL10n.exportTitle),
      saveLabel: context.tr(AppL10n.dialogSave),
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
