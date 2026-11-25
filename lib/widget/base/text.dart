import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/provider/toggle.dart';

import 'advance_text/advance_text.dart';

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
      overflow: overflow,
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
