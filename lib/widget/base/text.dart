import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/provider/toggle.dart';

import 'advance_text/advance_text.dart';
import 'tooltip.dart';

class const BaseText(
  final String data, {
  super.key,
  final double? fontSize,
  final Color? color,
  final TextStyle? style,
  final FontWeight? fontWeight,
  final int? maxLines = 1,
  final TextOverflow overflow = TextOverflow.ellipsis,
  final TextAlign? textAlign,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // 省略号和「不限行数」在引擎里是冲突的：段落样式带上省略号、又没给
    // maxLines 时，引擎按一行排完就截断（实测 maxLines: null + ellipsis
    // 只出一行高 20，换成 clip 才是两行 40）。所以不限行数时把 overflow
    // 让给 clip —— 没有行数上限本来也不会溢出，等价于「正常换行」。
    return Text(
      data,
      style:
          style ??
          Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontSize: fontSize,
            color: color,
            fontWeight: fontWeight,
          ),
      maxLines: maxLines,
      overflow: maxLines == null ? TextOverflow.clip : overflow,
      textAlign: textAlign,
    );
  }
}

class const OneLineText(
  final String data, {
  super.key,
  final Color? color,
  final double? fontSize,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: 1,
      child: BaseText(
        data,
        color: color,
        fontSize: fontSize,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// 单行文本，只有被截断时才在悬停时显示完整内容。
///
/// 短文本也弹出气泡只是干扰，所以先用 TextPainter 量一遍：放得下就只是
/// 普通文本。测量用的 style 必须和 [BaseText] 实际渲染的一致，否则「刚好
/// 差一个字」的名字会判断反。
class const OverflowText(
  final String data, {
  super.key,
  final double? fontSize,
  final Color? color,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final TextStyle? style = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(fontSize: fontSize, color: color);
    final Widget text = BaseText(data, fontSize: fontSize, color: color);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final TextPainter painter = TextPainter(
          text: TextSpan(text: data, style: style),
          maxLines: 1,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        return painter.didExceedMaxLines
            ? EasyTooltip(tip: data, child: text)
            : text;
      },
    );
  }
}

class const EasyAdvanceText(
  final String data, {
  super.key,
  final int maxLines = 1,
  final TextStyle? style,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AdvanceText(
      data,
      maxLines: maxLines,
      ellipsisPosition: ref.watch(isEllipsisMiddleProvider) ? .middle : .end,
      style: style,
    );
  }
}

class const EasyAdvanceRichText(
  final InlineSpan richText, {
  super.key,
  final int maxLines = 1,
  final TextStyle? style,
  final TextAlign? textAlign,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AdvanceText.rich(
      richText,
      maxLines: maxLines,
      ellipsisPosition: ref.watch(isEllipsisMiddleProvider) ? .middle : .end,
      textAlign: textAlign ?? .left,
      style: style,
    );
  }
}
