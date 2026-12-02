import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/model/tv.dart';
import 'package:once_power/widget/action/input.dart';
import 'package:once_power/widget/base/dialog.dart';

/// 点分组标题上的编辑图标：改这个分组的显示名。
///
/// 只改显示名（写进 `TVLayout.renamed`），不动解析结果——下次重新扫描时文件
/// 仍按文件名归回原组。清空输入等于恢复解析出来的原名。
Future<void> showTvRenameDialog(
  BuildContext context,
  TVGroup group,
  void Function(String name) onSave,
) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext _) =>
        _TvRenameDialog(initial: group.label, onSave: onSave),
  );
}

class _TvRenameDialog extends StatefulWidget {
  const _TvRenameDialog({required this.initial, required this.onSave});

  final String initial;
  final void Function(String name) onSave;

  @override
  State<_TvRenameDialog> createState() => _TvRenameDialogState();
}

class _TvRenameDialogState extends State<_TvRenameDialog> {
  late final TextEditingController controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return EasyDialog(
      title: context.tr(AppL10n.tvRename),
      padding: const EdgeInsets.symmetric(horizontal: AppNumber.padding),
      // 不用自己 `Navigator.pop`：`EasyDialog` 的保存按钮点完会关弹窗
      // （`autoPop` 默认 true）。这里再 pop 一次就把底下那一页也关掉了，
      // 剩下空白的 Navigator —— 用户看到的就是「保存之后黑屏」。
      onSave: () => widget.onSave(controller.text),
      child: EasyInput(
        hintText: context.tr(AppL10n.tvRenameHint),
        value: controller.text,
        onChanged: (String value) => controller.text = value,
      ),
    );
  }
}
