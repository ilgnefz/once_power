import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/tv/tv_rule.dart';
import 'package:once_power/model/tv_rule.dart';
import 'package:once_power/provider/tv_rule.dart';

import 'template_controller.dart';

/// 一套模板的输入框：上面一行小字说明这是剧集 / 番剧还是电影，下面是被边框
/// 包住的编辑区。
///
/// 变量以标签形式躺在编辑区里，点 [insert] 从光标处插进去；普通文字随便打，
/// 换行会被挡掉（文件名里不能有换行）。
class TVTemplateEditor extends ConsumerStatefulWidget {
  const TVTemplateEditor({
    super.key,
    required this.target,
    required this.onActivate,
  });

  final TVRuleTarget target;

  /// 聚焦（点进输入框）时通知外面「顶部标签现在该往这个框里插」。
  final VoidCallback onActivate;

  @override
  ConsumerState<TVTemplateEditor> createState() => TVTemplateEditorState();
}

class TVTemplateEditorState extends ConsumerState<TVTemplateEditor> {
  late final TVTemplateController _controller = TVTemplateController(
    template: _read(),
  );
  final FocusNode _focus = FocusNode();

  /// 读当前模板：设置里空着就用默认写法（`{fileName}`），输入框里也就直接
  /// 显示那个标签，而不是空着一块、实际却在按默认值改名。
  String _read() => tvTemplateOf(widget.target, switch (widget.target) {
    TVRuleTarget.tv => ref.read(tvNameTemplateProvider),
    TVRuleTarget.movie => ref.read(movieNameTemplateProvider),
  });

  void _save() => switch (widget.target) {
    TVRuleTarget.tv =>
      ref.read(tvNameTemplateProvider.notifier).update(_controller.template),
    TVRuleTarget.movie =>
      ref.read(movieNameTemplateProvider.notifier).update(_controller.template),
  };

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChanged);
  }

  void _onFocusChanged() {
    if (_focus.hasFocus) widget.onActivate();
  }

  /// 在光标处插入一个变量；有选中内容就替换掉。
  ///
  /// 变量在编辑框里只占一个字符，所以插入后退格是整块删；光标放到它后面，
  /// 用户接着点下一个标签就能一路串下去。
  void insert(TVNameField field) {
    final TextEditingValue value = _controller.value;
    final TextSelection selection = value.selection;
    final int start = selection.isValid ? selection.start : value.text.length;
    final int end = selection.isValid ? selection.end : value.text.length;
    _controller.value = TextEditingValue(
      text: value.text.replaceRange(start, end, field.glyph),
      selection: TextSelection.collapsed(offset: start + 1),
    );
    _focus.requestFocus();
    widget.onActivate();
    _save();
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocusChanged);
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    // 行距放宽一点：模板里常常是「变量 + 分隔符 + 变量」，默认字高挤在一起时
    // 换行后的两行几乎贴住，看不清哪段在哪行。
    final TextStyle? textStyle = theme.textTheme.bodyMedium?.copyWith(
      height: 1.6,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr(
            widget.target == TVRuleTarget.movie
                ? AppL10n.tvRuleMovie
                : AppL10n.tvRuleTv,
          ),
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: 12,
            color: theme.hintColor,
          ),
        ),
        const SizedBox(height: AppNumber.spaceSmall),
        Container(
          padding: const .symmetric(
            horizontal: AppNumber.paddingSmall,
            vertical: 6.0,
          ),
          decoration: BoxDecoration(
            borderRadius: .circular(AppNumber.radiusSmall),
            border: .all(color: theme.colorScheme.outline),
          ),
          child: TextField(
            controller: _controller,
            focusNode: _focus,
            onChanged: (_) => _save(),
            style: textStyle,
            cursorHeight: 18,
            // 与 `TVTemplateController` 里给标签留缝的补偿值是同一个数。
            cursorWidth: TVTemplateController.cursorWidth,
            cursorRadius: const .circular(AppNumber.radiusSmall),
            maxLines: null,
            // 换行打不进模板：文件名里不能有换行，回车留给「上一步/下一步」。
            inputFormatters: [
              FilteringTextInputFormatter.deny(RegExp(r'[\r\n]')),
            ],
            decoration: const InputDecoration(
              isCollapsed: true,
              border: InputBorder.none,
            ),
          ),
        ),
      ],
    );
  }
}
