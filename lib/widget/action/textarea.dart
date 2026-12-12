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
      padding: const .symmetric(vertical: AppNumber.paddingSmall),
      decoration: BoxDecoration(
        color: theme.inputDecorationTheme.fillColor,
        borderRadius: .circular(AppNumber.radius),
        border: .all(
          color: theme.inputDecorationTheme.outlineBorder!.color,
          width: theme.inputDecorationTheme.outlineBorder!.width,
        ),
      ),
      child: ScrollConfiguration(
        // 多行 TextField 的滚动条是 EditableText 自己在内部加的 overlay
        // Scrollbar：它和文字共用同一个盒子的右边界，所以会盖住行尾字符。
        // 内部会强制 `scrollbars: _isMultiline`，外面套 `copyWith(scrollbars:
        // false)` 会被覆盖；但它最终仍把绘制委托给祖先的 [buildScrollbar]，
        // 所以换成不画滚动条的行为即可。
        behavior: const _NoScrollbarBehavior(),
        child: TextField(
          controller: controller,
          readOnly: readOnly,
          onChanged: onChanged,
          minLines: minLines,
          maxLines: maxLines,
          cursorHeight: 16,
          cursorRadius: const .circular(AppNumber.radiusSmall),
          style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: theme.inputDecorationTheme.hintStyle,
            border: .none,
            isCollapsed: true,
            contentPadding: const .symmetric(
              horizontal: AppNumber.paddingMedium,
            ),
          ),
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
      padding: const .symmetric(vertical: AppNumber.paddingSmall),
      decoration: BoxDecoration(
        color: theme.inputDecorationTheme.fillColor,
        borderRadius: .circular(AppNumber.radius),
        border: .all(
          color: theme.inputDecorationTheme.outlineBorder!.color,
          width: theme.inputDecorationTheme.outlineBorder!.width,
        ),
      ),
      child: SingleChildScrollView(
        padding: const .symmetric(horizontal: AppNumber.paddingMedium),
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

/// 只滚动、不画滚动条。
///
/// `EditableText` 只认祖先 `ScrollBehavior.buildScrollbar`，并且会把
/// `scrollbars` 强制改回 `_isMultiline`；换掉这个实现才能在多行输入框上去掉
/// 那条压住文字的 overlay 滚动条。滚轮、方向键、拖选滚动都不受影响。
class _NoScrollbarBehavior extends ScrollBehavior {
  const _NoScrollbarBehavior();

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}
