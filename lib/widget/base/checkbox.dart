import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';

class const EasyCheckbox({
  super.key,

  /// null 表示部分选中（三态横杠）；传 null 时会自动打开 [Checkbox.tristate]。
  required final bool? checked,
  required final Function(bool?)? onChanged,
  final String? label,
  final double space = 0,
  final double splashRadius = 16.0,
  final Widget? child,

  /// 方块边长。null 时沿用 Material 的 18，连两侧点击热区一共占 32 宽。
  ///
  /// 传了值就只占这么宽，方块贴着行首 —— 默认那 32 宽里有 7px 空白，和别的
  /// 文字并排时看着会像「缩进了一点」。小于 18 时整体等比缩放，方块跟着小
  /// 一圈（菜单这类紧凑行用 16，配 13 号字）。
  final double? size,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    Widget checkbox = Checkbox(
      value: checked,
      // 只有 checked 为 null 时才开三态，其它调用点行为不变；
      // 反过来 tristate: false 时 value 为 null 会触发断言。
      tristate: checked == null,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
      splashRadius: splashRadius,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      side: theme.checkboxTheme.side,
      checkColor: Colors.white,
      fillColor: theme.checkboxTheme.fillColor,
      mouseCursor: SystemMouseCursors.click,
      onChanged: onChanged,
    );

    if (size != null) {
      // 方块的 18 是画死的（[Checkbox.width]），压小布局盒只会让它居中溢出，
      // 所以要先把盒子定成 18，再整体缩到 size。
      checkbox = SizedBox(
        width: size,
        height: size,
        child: FittedBox(
          child: SizedBox(
            width: Checkbox.width,
            height: Checkbox.width,
            child: checkbox,
          ),
        ),
      );
    }

    Widget row = Row(
      mainAxisSize: .min,
      mainAxisAlignment: .start,
      crossAxisAlignment: .center,
      children: [
        checkbox,
        if (label != null)
          Text(
            label!,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
          ),
        if (space > 0) SizedBox(width: space),
        ?child,
      ],
    );

    // 外壳固定 widgetHeight，checkbox/文字保持原尺寸、垂直居中。
    return RepaintBoundary(
      child: SizedBox(
        height: AppNumber.widgetHeight,
        child: Row(
          mainAxisSize: .min,
          crossAxisAlignment: .center,
          children: [label == null && child == null ? checkbox : row],
        ),
      ),
    );
  }
}
