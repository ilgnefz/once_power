import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/enmu/tv.dart';
import 'package:once_power/model/tv.dart';
import 'package:once_power/widget/base/icon.dart';

/// 影视视图里一条分组标题：类别图标 + 组名 + 改名按钮。
///
/// 叫「分组标题」而不是「文件夹标题」：这里的 `group` 是 `TVGroup`（一部剧的
/// 一季、一部番、一部电影，或「其他」），和磁盘上的文件夹没有对应关系。
///
/// 展开 / 收起箭头不在这里 —— `DragExpansionStyle.expandIcon` 由组件画在行尾，
/// 换图标或隐藏都改 style 就行，标题内容不用管展开状态。
class TvGroupHeader extends StatelessWidget {
  const TvGroupHeader({
    super.key,
    required this.group,
    required this.onRename,
    this.onSplit,
  });

  final TVGroup group;
  final VoidCallback onRename;

  /// 只有疑似多季混放的组才传：点它打开拆分弹窗。
  final VoidCallback? onSplit;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    // 高度交给 `DragExpansionStyle.folderHeight`：这里再写死一个高度，只要和
    // 行高差一点，标题条上下就会各留一条缝（看着像组间距没清干净）。
    //
    // 左右内边距写在这里：标题条的底色是外层那条 Container 的 decoration，
    // 条内的图标 / 文字相对底色边缘的位置只由这一层决定。右侧离边距的那段
    // 留给展开箭头，在 `_style` 的 `folderPadding` 里调。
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
          if (onSplit != null) ...[
            const SizedBox(width: AppNumber.spaceSmall),
            GestureDetector(
              onTap: onSplit,
              child: Text(
                context.tr(AppL10n.tvMixHint),
                style: TextStyle(fontSize: 11, color: scheme.error),
              ),
            ),
          ],
          const SizedBox(width: AppNumber.spaceSmall),
          // 不加 tooltip：图标本身已经够明确，悬停提示会挡住下面那一行。
          ClickIcon(
            icon: Icons.edit_outlined,
            iconSize: 18.0,
            size: 24.0,
            onPressed: onRename,
          ),
          // 这 4px 加上 `folderPadding` 的右内边距，就是编辑图标到箭头之间
          // 的距离：两个可点区域挨太近时，改名字容易点到展开。
          const SizedBox(width: AppNumber.spaceSmall),
        ],
      ),
    );
  }
}
