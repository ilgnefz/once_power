import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:once_power/widget/base/input.dart';

class const EasyInput({
  super.key,
  required final String hintText,
  final String? value,
  final bool obscureText = false,
  final String? suffixIcon,
  final String? suffixTip,

  /// 输入框左侧的内容（比如上传文件后的文件名胶囊）。
  final Widget? leading,

  /// 输入框为空时也显示清除按钮。
  ///
  /// 左侧挂着上传的 txt 时用：那会儿输入框里一个字符都没有，但用户仍然需要
  /// 一个「把这次上传扔掉」的入口。
  final bool showClear = false,

  /// 点清除按钮时除了清空输入框，还要一起清掉的东西。
  final void Function()? onClear,

  /// 光标在开头（前面没有内容）时按退格。
  ///
  /// 输入框自己删不到前面的内容，把这个机会交给上层 —— 用来删掉左侧挂着的
  /// 上传文件，否则只能去点清除按钮。
  final void Function()? onBackspaceAtStart,

  /// 自定义尾部控件（比如密钥输入框的「显示 / 隐藏」眼睛），排在最后。
  final Widget? suffix,
  required final void Function(String) onChanged,
  final void Function()? onSuffixPressed,
  final void Function()? onSuffixLongPressed,
}) extends StatefulWidget {
  @override
  State<EasyInput> createState() => _EasyInputState();
}

class _EasyInputState extends State<EasyInput> {
  late final TextEditingController controller;

  @override
  void initState() {
    super.initState();
    controller = TextEditingController(text: widget.value ?? '');
  }

  @override
  void didUpdateWidget(covariant EasyInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != null && widget.value != oldWidget.value) {
      if (controller.text != widget.value) controller.text = widget.value!;
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void clear() {
    controller.clear();
    widget.onChanged('');
    widget.onClear?.call();
  }

  @override
  Widget build(BuildContext context) {
    ThemeData theme = Theme.of(context);

    final Widget input = Container(
      padding: .symmetric(horizontal: AppNumber.paddingMedium),
      height: AppNumber.widgetHeight,
      width: double.infinity,
      decoration: BoxDecoration(
        color: theme.inputDecorationTheme.fillColor,
        borderRadius: .circular(AppNumber.radius),
        border: Border.all(
          color: theme.inputDecorationTheme.outlineBorder!.color,
          width: theme.inputDecorationTheme.outlineBorder!.width,
        ),
      ),
      alignment: .center,
      child: Row(
        spacing: AppNumber.spaceSmall,
        children: [
          if (widget.leading != null) widget.leading!,
          Expanded(
            child: BaseInput(
              hintText: widget.hintText,
              controller: controller,
              obscureText: widget.obscureText,
              onChanged: (value) {
                setState(() {});
                widget.onChanged(value);
              },
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (BuildContext _, TextEditingValue value, _) {
              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                transitionBuilder: (Widget child, Animation<double> animation) {
                  return FadeTransition(opacity: animation, child: child);
                },
                child: value.text.isEmpty && !widget.showClear
                    ? const SizedBox.shrink()
                    : ClickIcon(
                        onPressed: clear,
                        icon: Icons.close_rounded,
                        iconSize: 16,
                        size: 24,
                      ),
              );
            },
          ),
          if (widget.suffixIcon != null)
            ClickIcon(
              tip: widget.suffixTip,
              onPressed: widget.onSuffixPressed,
              onLongPress: widget.onSuffixLongPressed,
              svg: widget.suffixIcon!,
              iconSize: 18,
              size: 24,
            ),
          if (widget.suffix != null) widget.suffix!,
        ],
      ),
    );

    if (widget.onBackspaceAtStart == null) return input;
    // 退格在输入框内部删不到东西时（光标已经在开头）交给上层：比如把左侧
    // 挂着的上传文件删掉。这个 Focus 只在事件冒泡时被问到，自己不拿焦点。
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: (FocusNode _, KeyEvent event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        if (event.logicalKey != LogicalKeyboardKey.backspace) {
          return KeyEventResult.ignored;
        }
        final TextSelection selection = controller.selection;
        // 有选区（哪怕从 0 开始）先让输入框自己删掉选中的文字。
        if (!selection.isCollapsed || selection.baseOffset != 0) {
          return KeyEventResult.ignored;
        }
        widget.onBackspaceAtStart!();
        return KeyEventResult.handled;
      },
      child: input,
    );
  }
}
