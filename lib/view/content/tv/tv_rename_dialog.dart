import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_dropdown/flutter_dropdown.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/enmu/tv.dart';
import 'package:once_power/model/tv.dart';
import 'package:once_power/widget/action/input.dart';
import 'package:once_power/widget/base/dialog.dart';
import 'package:once_power/widget/base/text.dart';
import 'package:once_power/widget/setting/menu.dart';

/// 影视模式的分组弹窗：改名（点分组标题上的编辑图标）和新建分组共用一个。
///
/// 只改显示名和类型（写进 `TVLayout.renamed` / `TVLayout.kinds`），不动解析
/// 结果——下次重新扫描时文件仍按文件名归回原组。清空输入等于恢复解析名；
/// 类型选回原类型就等于移除覆盖。打开入口统一在 `core/dialog.dart`
/// （`showTvRenameDialog` / `showTvAddDialog`）。
class TvNameDialog extends StatefulWidget {
  const TvNameDialog({
    super.key,
    required this.title,
    required this.initial,
    required this.initialKind,
    required this.requireName,
    required this.onSave,
  });

  final String title;
  final String initial;
  final TVKind initialKind;

  /// 名称必填——空名字建出来的组在列表里没有标题，用户自己也认不出是哪个。
  final bool requireName;
  final void Function(String name, TVKind kind) onSave;

  @override
  State<TvNameDialog> createState() => _TvNameDialogState();
}

class _TvNameDialogState extends State<TvNameDialog> {
  late final TextEditingController controller = TextEditingController(
    text: widget.initial,
  );
  late TVKind _kind = widget.initialKind;
  String? _error;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void _save() {
    final String name = normalizeTVNameRule(controller.text);
    if (widget.requireName && name.isEmpty) {
      setState(() => _error = context.tr(AppL10n.tvGroupNameRequired));
      return;
    }
    widget.onSave(name, _kind);
    // 不用 `EasyDialog` 的 `autoPop`：校验没过时弹窗必须留着（关掉就把用户
    // 填的内容也丢了），所以保存成功后在这里自己 pop 一次。
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return EasyDialog(
      title: widget.title,
      padding: const EdgeInsets.symmetric(horizontal: AppNumber.padding),
      autoPop: false,
      onSave: _save,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          EasyInput(
            hintText: context.tr(
              widget.requireName
                  ? AppL10n.tvAddGroupHint
                  : AppL10n.tvRenameHint,
            ),
            value: controller.text,
            onChanged: (value) {
              controller.text = value;
              // 名字一改，「名称为空」的提示就不该再挂着。
              if (_error != null) setState(() => _error = null);
            },
          ),
          if (_kind == TVKind.series || _kind == TVKind.anime) ...[
            const SizedBox(height: AppNumber.spaceSmall),
            BaseText(
              context.tr(AppL10n.tvRenameSeasonHint),
              maxLines: null,
              fontSize: 12,
              color: Theme.of(context).hintColor,
            ),
          ],
          const SizedBox(height: AppNumber.spaceSmall),
          SettingMenu<TVKind>.dropdown(
            label: context.tr(AppL10n.tvKind),
            value: _kind,
            width: 112.0,
            items: TVKind.values.map((TVKind kind) {
              return TextDropdownItem<TVKind>(kind, label: kind.label);
            }).toList(),
            onChanged: (TVKind value) => setState(() {
              _kind = value;
              _error = null;
            }),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppNumber.spaceSmall),
            BaseText(
              _error!,
              maxLines: null,
              fontSize: 12,
              color: Theme.of(context).colorScheme.error,
            ),
          ],
        ],
      ),
    );
  }
}
