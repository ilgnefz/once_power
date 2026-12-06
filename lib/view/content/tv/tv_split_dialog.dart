import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_dropdown/flutter_dropdown.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/tv/tv_mix.dart';
import 'package:once_power/enmu/tv.dart';
import 'package:once_power/widget/action/input.dart';
import 'package:once_power/widget/base/dialog.dart';
import 'package:once_power/widget/base/frosted_dialog.dart';
import 'package:once_power/widget/base/text.dart';
import 'package:once_power/widget/setting/menu.dart';

/// 分组标题栏上「疑似多季」的确认弹窗。
///
/// 检测只负责发现，拆分必须用户点头：剧名、每季集数、类型都由用户确认，
/// 确认后把 `文件 id → 新分组 id` 交给调用方写进 `TVLayout.moved`。
Future<void> showTvSplitDialog(
  BuildContext context,
  TVMixHint hint,
  void Function(String title, int perSeason, TVKind kind) onConfirm,
) => showFrostedCompactDialog<void>(
  context: context,
  builder: (_) => _TvSplitDialog(hint: hint, onConfirm: onConfirm),
);

class _TvSplitDialog extends StatefulWidget {
  const _TvSplitDialog({required this.hint, required this.onConfirm});

  final TVMixHint hint;
  final void Function(String title, int perSeason, TVKind kind) onConfirm;

  @override
  State<_TvSplitDialog> createState() => _TvSplitDialogState();
}

class _TvSplitDialogState extends State<_TvSplitDialog> {
  late final TextEditingController _title = TextEditingController(
    text: widget.hint.folderName,
  );
  late final TextEditingController _perSeason = TextEditingController(
    text: '${widget.hint.perSeason}',
  );
  TVKind _kind = TVKind.series;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _perSeason.dispose();
    super.dispose();
  }

  void _save() {
    final int? perSeason = int.tryParse(_perSeason.text.trim());
    if (perSeason == null ||
        perSeason < 1 ||
        perSeason >= widget.hint.fileCount) {
      setState(() {
        _error = context.tr(
          AppL10n.tvSplitInvalid,
          namedArgs: <String, String>{'max': '${widget.hint.fileCount - 1}'},
        );
      });
      return;
    }
    if (_title.text.trim().isEmpty) {
      setState(() => _error = context.tr(AppL10n.tvSplitNameRequired));
      return;
    }
    widget.onConfirm(_title.text.trim(), perSeason, _kind);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return EasyDialog(
      title: context.tr(AppL10n.tvSplitTitle),
      padding: const EdgeInsets.symmetric(horizontal: AppNumber.padding),
      saveLabel: context.tr(AppL10n.tvSplitConfirm),
      // 校验没过时要留下来让用户改，不能自动关。
      autoPop: false,
      onSave: _save,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BaseText(
            context.tr(
              AppL10n.tvSplitBody,
              namedArgs: <String, String>{
                'count': '${widget.hint.fileCount}',
                'perSeason': '${widget.hint.perSeason}',
              },
            ),
            maxLines: null,
            fontSize: 12,
            color: Theme.of(context).hintColor,
          ),
          const SizedBox(height: AppNumber.space),
          EasyInput(
            hintText: context.tr(AppL10n.tvSplitNameHint),
            value: _title.text,
            onChanged: (String value) => _title.text = value,
          ),
          const SizedBox(height: AppNumber.spaceSmall),
          EasyInput(
            hintText: context.tr(AppL10n.tvSplitPerSeasonHint),
            value: _perSeason.text,
            onChanged: (String value) => _perSeason.text = value,
          ),
          const SizedBox(height: AppNumber.spaceSmall),
          SettingMenu<TVKind>.dropdown(
            label: context.tr(AppL10n.tvKind),
            value: _kind,
            width: 168,
            items: TVKind.values.map((TVKind kind) {
              return TextDropdownItem<TVKind>(kind, label: kind.label);
            }).toList(),
            onChanged: (TVKind value) => setState(() => _kind = value),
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
