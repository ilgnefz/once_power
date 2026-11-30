import 'package:material_ui/material_ui.dart';
import 'package:once_power/widget/base/rich_text.dart';

/// 一条菜单描述的统一拼装器。
///
/// 句式模板放在翻译文件里，`<b>…</b>` 包住的是用户填的值、序号、类型这些
/// 「会变的部分」，统一套主题色；整条菜单取消勾选时整行走灰色，和左边的动词
/// 一起变灰，一眼能看出哪条没启用。
///
/// 之所以不在代码里拼字符串：中英文的语序不一样（「到后面第 1 个」vs
/// "to position 1 from the back"），把整句交给翻译串，各语言自己决定词序。
class DirectiveSentence {
  DirectiveSentence(BuildContext context, {required bool checked})
    : _context = context,
      _base = _baseStyle(context, checked: checked),
      _highlight = _baseStyle(context, checked: checked, highlight: true);

  final BuildContext _context;
  final TextStyle _base;
  final TextStyle _highlight;
  final List<InlineSpan> _spans = <InlineSpan>[];

  static TextStyle _baseStyle(
    BuildContext context, {
    required bool checked,
    bool highlight = false,
  }) {
    final ThemeData theme = Theme.of(context);
    final TextStyle base = (theme.textTheme.bodyMedium ?? const TextStyle())
        .copyWith(fontSize: 14, height: 1.2);
    if (!checked) return base.copyWith(color: Colors.grey);
    return highlight
        ? base.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w500,
          )
        : base;
  }

  /// 普通文字。
  void plain(String text) => _spans.add(TextSpan(text: text));

  /// 只有值、没有固定措辞的片段（比如引号里的用户输入）。
  void value(String text) =>
      _spans.add(TextSpan(text: text, style: _highlight));

  /// 套一句翻译模板，`<b>` 片段和 `{x}` 占位符分别由 [marks] 与 [args] 处理。
  void tr(String key, {Map<String, String>? args}) {
    _spans.addAll(
      trSpans(
        _context,
        key,
        namedArgs: args,
        style: _base,
        marks: <String, TextStyle>{'b': _highlight},
      ),
    );
  }

  InlineSpan get span => TextSpan(children: _spans, style: _base);
}

/// 菜单描述：单行、超长省略。
class DirectiveText extends StatelessWidget {
  const DirectiveText(this.sentence, {super.key});

  final DirectiveSentence sentence;

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: sentence.span,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
