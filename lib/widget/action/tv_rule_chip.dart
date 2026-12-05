import 'package:material_ui/material_ui.dart';
import 'package:once_power/config/theme/chip.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/model/tv_rule.dart';

/// 一组变量标签：一个小标题 + 若干可点的标签。
///
/// 分组只影响摆放（资料 / 集数 / 文件），两套模板共用同一组变量；电影那边
/// 用不上的季集标签由 [disabled] 置灰，点了也不插。
class TVRuleChipGroup extends StatelessWidget {
  const TVRuleChipGroup({
    super.key,
    required this.group,
    this.disabled = false,
    required this.onTap,
  });

  final TVNameGroup group;
  final bool disabled;
  final ValueChanged<TVNameField> onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final List<TVNameField> fields = TVNameField.values
        .where((TVNameField field) => field.group == group)
        .toList();
    if (fields.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: AppNumber.spaceMedium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            group.label,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 12,
              color: theme.hintColor,
            ),
          ),
          const SizedBox(height: AppNumber.spaceSmall + 2),
          Wrap(
            spacing: AppNumber.paddingMedium,
            runSpacing: AppNumber.paddingMedium,
            children: [
              for (final TVNameField field in fields)
                TVRuleChip(
                  label: field.label,
                  disabled: disabled,
                  onTap: () => onTap(field),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 变量小标签：顶部那排可点击的变量，和输入框里已经插入的变量共用这一套样式。
///
/// [onTap] 为空时是纯展示（输入框里那种）：外面再套 `IgnorePointer`，点到标签
/// 上的手指 / 鼠标落到的是文本本身，光标才跟着走。
class TVRuleChip extends StatelessWidget {
  const TVRuleChip({
    super.key,
    required this.label,
    this.onTap,
    this.disabled = false,
    this.fontSize = 12,
    this.height = 24,
    this.padding = AppNumber.paddingMedium,
  });

  final String label;
  final VoidCallback? onTap;
  final bool disabled;
  final double fontSize;
  final double height;
  final double padding;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final EasyChipTheme? chip = theme.extension<EasyChipTheme>();
    final BorderRadius radius = BorderRadius.circular(AppNumber.radiusSmall);
    final Color background = disabled
        ? theme.colorScheme.onSurface.withValues(alpha: .04)
        : (chip?.backgroundColor ??
              theme.colorScheme.primary.withValues(alpha: .1));
    final TextStyle? textStyle = (chip?.textStyle ?? theme.textTheme.bodySmall)
        ?.copyWith(
          fontSize: fontSize,
          color: disabled ? theme.disabledColor : null,
        );

    final Widget content = Container(
      height: height,
      padding: EdgeInsets.symmetric(horizontal: padding),
      // 宽度要裹住文字：`Container` 的 `alignment` 会套一层 `Align`，而 Align
      // 在「宽度有界、没有 widthFactor」时会一路撑满，标签就变成整行宽。
      // Row 用 min 是按子宽收缩的。
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [Text(label, maxLines: 1, softWrap: false, style: textStyle)],
      ),
    );

    return Material(
      color: background,
      borderRadius: radius,
      child: onTap == null || disabled
          ? content
          : InkWell(
              onTap: onTap,
              borderRadius: radius,
              mouseCursor: SystemMouseCursors.click,
              child: content,
            ),
    );
  }
}
