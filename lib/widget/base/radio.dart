import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';

class EasyRadio<T> extends StatelessWidget {
  const EasyRadio({
    super.key,
    required this.label,
    this.mainAxisSize = MainAxisSize.min,
    required this.value,
    this.space = 8,
    this.trailing,
  });

  final String label;
  final MainAxisSize mainAxisSize;
  final T value;
  final double space;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    // 单选没有「取消选中」：点已选中项时 Radio 内部会先把它当成取消再丢掉，分组收不到回调，
    // 外面的大项就切不回来。所以按下时直接把本项交给分组，重复选中也能生效。
    // 只包 radio + 文字：右边挂的输入框、下拉框不该因为被点一下就改选这一项，它们等值真的
    // 变了以后再把大项和这个 radio 一起切过去（各弹窗的 onXxxChanged 里负责）。
    final group = RadioGroup.maybeOf<T>(context);
    // 外壳固定 widgetHeight，radio 与文字保持原尺寸、垂直居中。
    return SizedBox(
      height: AppNumber.widgetHeight,
      child: Row(
        mainAxisSize: mainAxisSize,
        crossAxisAlignment: .center,
        children: [
          Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: group == null ? null : (_) => group.onChanged(value),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: .center,
              children: [
                Radio<T>(
                  mouseCursor: SystemMouseCursors.click,
                  value: value,
                  side: theme.checkboxTheme.side,
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[SizedBox(width: space), trailing!],
        ],
      ),
    );
  }
}
