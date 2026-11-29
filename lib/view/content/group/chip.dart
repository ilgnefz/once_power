import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:once_power/widget/base/text.dart';

/// 组名小标签。编辑组弹窗里横向排开，右边的叉删掉这个组。
///
/// 只显示组名、不显示数量：组名是用户自己起的，一眼就能认出是哪一个；挂上
/// 「12 个文件」反而把标签撑宽，一排排不下几个。
class GroupChip extends StatelessWidget {
  const GroupChip({super.key, required this.label, this.onDelete});

  final String label;
  final void Function()? onDelete;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      height: 26,
      padding: .only(
        left: AppNumber.paddingMedium,
        right: onDelete == null ? AppNumber.paddingMedium : 0,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: .1),
        borderRadius: .circular(AppNumber.radiusSmall),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          BaseText(label, fontSize: 12),
          if (onDelete != null)
            ClickIcon(
              onPressed: onDelete,
              icon: Icons.close_rounded,
              iconSize: 12,
              size: 22,
              color: Colors.black26,
            ),
        ],
      ),
    );
  }
}
