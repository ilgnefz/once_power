import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_dropdown/flutter_dropdown.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/enmu/tv.dart';
import 'package:once_power/model/tv.dart';
import 'package:once_power/widget/action/input.dart';
import 'package:once_power/widget/base/dialog.dart';
import 'package:once_power/widget/setting/menu.dart';

/// 点分组标题上的编辑图标：改显示名，也能改类型。
///
/// 只改这两样显示状态（写进 `TVLayout.renamed` / `TVLayout.kinds`），不动解析
/// 结果——下次重新扫描时文件仍按文件名归回原组。清空输入等于恢复解析名；
/// 类型选回原类型就等于移除覆盖。
Future<void> showTvRenameDialog(
  BuildContext context,
  TVGroup group,
  void Function(String name, TVKind kind) onSave,
) => showDialog<void>(
  context: context,
  builder: (_) => _TvRenameDialog(
    initial: group.label,
    initialKind: group.kind,
    parsedKind: TVGroup.fromId(group.id)?.kind ?? group.kind,
    onSave: onSave,
  ),
);

class _TvRenameDialog extends StatefulWidget {
  const _TvRenameDialog({
    required this.initial,
    required this.initialKind,
    required this.parsedKind,
    required this.onSave,
  });

  final String initial;
  final TVKind initialKind;
  final TVKind parsedKind;
  final void Function(String name, TVKind kind) onSave;

  @override
  State<_TvRenameDialog> createState() => _TvRenameDialogState();
}

class _TvRenameDialogState extends State<_TvRenameDialog> {
  late final TextEditingController controller = TextEditingController(
    text: widget.initial,
  );
  late TVKind _kind = widget.initialKind;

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
      onSave: () => widget.onSave(controller.text, _kind),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          EasyInput(
            hintText: context.tr(AppL10n.tvRenameHint),
            value: controller.text,
            onChanged: (value) => controller.text = value,
          ),
          const SizedBox(height: AppNumber.spaceSmall),
          SettingMenu<TVKind>.dropdown(
            label: context.tr(AppL10n.tvKind),
            value: _kind,
            width: 160,
            items: TVKind.values.map((TVKind kind) {
              return TextDropdownItem<TVKind>(kind, label: kind.label);
            }).toList(),
            onChanged: (TVKind value) => setState(() => _kind = value),
          ),
        ],
      ),
    );
  }
}
