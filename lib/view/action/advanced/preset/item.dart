import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:once_power/widget/base/text.dart';

/// 预设列表的一行：`1. 名称` + 悬停才出现的操作按钮。
///
/// 三个按钮都只在悬停时出现：预设名本身很短，常驻三个图标会把名字挤没，
/// 也容易误点删除。
class PresetItem extends StatefulWidget {
  const PresetItem({
    super.key,
    required this.label,
    required this.onTap,
    required this.onRename,
    required this.onAppend,
    required this.onRemove,
  });

  final String label;
  final void Function() onTap;
  final void Function() onRename;
  final void Function() onAppend;
  final void Function() onRemove;

  @override
  State<PresetItem> createState() => _PresetItemState();
}

class _PresetItemState extends State<PresetItem> {
  bool hover = false;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => hover = true),
      onExit: (_) => setState(() => hover = false),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          mouseCursor: SystemMouseCursors.click,
          hoverColor: theme.colorScheme.primary.withValues(alpha: .08),
          child: Container(
            height: AppNumber.widgetHeight,
            padding: const EdgeInsets.symmetric(
              horizontal: AppNumber.paddingMedium,
            ),
            child: Row(
              children: [
                OneLineText(widget.label, fontSize: 12),
                if (hover) ...[
                  _ItemButton(
                    tip: context.tr(AppL10n.presetRename),
                    icon: Icons.drive_file_rename_outline_rounded,
                    onPressed: widget.onRename,
                  ),
                  _ItemButton(
                    tip: context.tr(AppL10n.presetAppend),
                    icon: Icons.playlist_add_rounded,
                    onPressed: widget.onAppend,
                  ),
                  _ItemButton(
                    tip: context.tr(AppL10n.presetDelete),
                    icon: Icons.close_rounded,
                    onPressed: widget.onRemove,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ItemButton extends StatelessWidget {
  const _ItemButton({this.tip, required this.icon, required this.onPressed});

  final String? tip;
  final IconData icon;
  final void Function() onPressed;

  @override
  Widget build(BuildContext context) {
    return ClickIcon(
      tip: tip,
      icon: icon,
      size: 18,
      iconSize: 13,
      color: Colors.grey,
      onPressed: onPressed,
    );
  }
}
