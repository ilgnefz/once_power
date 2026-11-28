import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/widget/action/dynamic_button.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:once_power/widget/base/text.dart';

/// 预设列表的一行：`1. 名称` + 操作按钮。
///
/// 改名、追加只在悬停时出现（名字本来就短，常驻会把它挤没）；删除常驻 ——
/// 删预设是常用操作，藏起来每次都要先悬停找位置。三个图标都能自解释，不挂
/// 悬停提示，只在名字被截断时用气泡显示全名。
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
                Expanded(child: OverflowText(widget.label, fontSize: 12)),
                DynamicButton(
                  isHover: hover,
                  icon: Icons.drive_file_rename_outline_rounded,
                  size: 18,
                  iconSize: 13,
                  onPressed: widget.onRename,
                ),
                DynamicButton(
                  isHover: hover,
                  icon: Icons.playlist_add_rounded,
                  size: 18,
                  iconSize: 13,
                  onPressed: widget.onAppend,
                ),
                ClickIcon(
                  icon: Icons.close_rounded,
                  size: 18,
                  iconSize: 13,
                  color: Colors.grey,
                  onPressed: widget.onRemove,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
