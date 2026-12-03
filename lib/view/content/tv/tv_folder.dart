import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/enmu/tv.dart';
import 'package:once_power/model/tv.dart';
import 'package:once_power/widget/base/icon.dart';

/// 影视视图里一条分组标题：类别图标 + 组名 + 改名按钮。
///
/// 展开 / 收起箭头不在这里 —— `DragExpansionStyle.expandIcon` 由组件画在行尾，
/// 换图标或隐藏都改 style 就行，标题内容不用管展开状态。
class TvFolderHeader extends StatelessWidget {
  const TvFolderHeader({
    super.key,
    required this.group,
    required this.onRename,
  });

  final TVGroup group;
  final VoidCallback onRename;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    // 高度交给 `DragExpansionStyle.folderHeight`：这里再写死一个高度，只要和
    // 行高差一点，标题条上下就会各留一条缝（看着像组间距没清干净）。
    //
    // 左右内边距写在这里而不是 `folderPadding`：外层 padding 只会把整块棕色
    // 条往里推，条内的图标 / 文字相对棕色边还是贴着的。
    return Container(
      padding: const .symmetric(horizontal: 6.0),
      decoration: BoxDecoration(borderRadius: .circular(AppNumber.radius)),
      child: Row(
        children: <Widget>[
          BaseIcon(
            svg: group.kind.icon,
            size: 20.0,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(width: AppNumber.spaceMedium),
          Expanded(
            child: Text(
              group.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          // 不加 tooltip：图标本身已经够明确，悬停提示会挡住下面那一行。
          ClickIcon(
            icon: Icons.edit_outlined,
            iconSize: 18.0,
            size: 24.0,
            onPressed: onRename,
          ),
          const SizedBox(width: AppNumber.spaceMedium),
        ],
      ),
    );
  }
}
