import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';

/// 多行输入框，样式跟 `EasyInput` 一致。
///
/// `EasyInput` 只支持单行（内部的 `BaseInput` 没有 `minLines/maxLines`），
/// 而预设文本动辄几百个字符，需要能换行显示、整段粘贴。
class EasyTextArea extends StatelessWidget {
  const EasyTextArea({
    super.key,
    required this.controller,
    required this.hintText,
    this.readOnly = false,
    this.minLines = 5,
    this.maxLines = 8,
    this.onChanged,
  });

  final TextEditingController controller;
  final String hintText;
  final bool readOnly;
  final int minLines;
  final int maxLines;
  final void Function(String)? onChanged;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppNumber.paddingMedium,
        vertical: AppNumber.paddingSmall,
      ),
      decoration: BoxDecoration(
        color: theme.inputDecorationTheme.fillColor,
        borderRadius: BorderRadius.circular(AppNumber.radius),
        border: Border.all(
          color: theme.inputDecorationTheme.outlineBorder!.color,
          width: theme.inputDecorationTheme.outlineBorder!.width,
        ),
      ),
      child: TextField(
        controller: controller,
        readOnly: readOnly,
        onChanged: onChanged,
        minLines: minLines,
        maxLines: maxLines,
        cursorHeight: 16,
        cursorRadius: const Radius.circular(AppNumber.radiusSmall),
        style: theme.textTheme.bodySmall?.copyWith(height: 1.5),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: theme.inputDecorationTheme.hintStyle,
          border: InputBorder.none,
          isCollapsed: true,
        ),
      ),
    );
  }
}

/// 只读的文本块：可以选中复制，但不给光标和输入法。
///
/// 预设的导出结果用它 —— 用户可能想手动挑一部分，`SelectableText` 比
/// 只读 `TextField` 更贴合「看内容」的场景。
class EasySelectableBox extends StatelessWidget {
  const EasySelectableBox({
    super.key,
    required this.text,
    this.hintText,
    this.maxHeight = 132,
  });

  final String text;
  final String? hintText;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(maxHeight: maxHeight),
      padding: const EdgeInsets.symmetric(
        horizontal: AppNumber.paddingMedium,
        vertical: AppNumber.paddingSmall,
      ),
      decoration: BoxDecoration(
        color: theme.inputDecorationTheme.fillColor,
        borderRadius: BorderRadius.circular(AppNumber.radius),
        border: Border.all(
          color: theme.inputDecorationTheme.outlineBorder!.color,
          width: theme.inputDecorationTheme.outlineBorder!.width,
        ),
      ),
      child: SingleChildScrollView(
        child: text.isEmpty
            ? Text(
                hintText ?? '',
                style: theme.inputDecorationTheme.hintStyle?.copyWith(
                  fontSize: 12,
                ),
              )
            : SelectableText(
                text,
                style: theme.textTheme.bodySmall?.copyWith(height: 1.5),
              ),
      ),
    );
  }
}
