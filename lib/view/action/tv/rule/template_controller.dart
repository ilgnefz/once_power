import 'package:material_ui/material_ui.dart';
import 'package:once_power/core/tv/tv_rule.dart';
import 'package:once_power/model/tv_rule.dart';
import 'package:once_power/widget/action/tv_rule_chip.dart';

/// 模板输入框的控制器：模板里的变量在编辑框里只占**一个字符**，由
/// [buildTextSpan] 画成小标签。
///
/// 不把 `{title}` 直接当文字摆着，是因为文字随时会被删掉半个、手改成
/// `{titl}`，模板就废了；换成单个标记字符后，变量在输入框里是一块整体 ——
/// 退格是整块删，选也选不到中间，用户打不出这个字符，也就不可能把它改坏。
/// 字符来自私有使用区（U+E000 起），字体没有字形，只当标记用。
class TVTemplateController extends TextEditingController {
  TVTemplateController({required String template})
    : super(text: templateToText(template));

  /// 输入框光标的宽度，`editor.dart` 里 `TextField.cursorWidth` 用的也是它。
  static const double cursorWidth = 2;

  /// 变量两侧留的缝（右侧就是内容到标签的实际距离）。
  static const double chipGap = 2.0;

  /// 存进设置的模板串（`{title}` 那种写法）。
  String get template => textToTemplate(text);

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final List<InlineSpan> spans = <InlineSpan>[];
    final StringBuffer buffer = StringBuffer();
    void flush() {
      if (buffer.isEmpty) return;
      spans.add(TextSpan(text: buffer.toString()));
      buffer.clear();
    }

    for (final int unit in text.codeUnits) {
      final String char = String.fromCharCode(unit);
      final TVNameField? field = TVNameField.fromGlyph(char);
      if (field == null) {
        buffer.write(char);
        continue;
      }
      flush();
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          // 左右留一点缝：变量和相邻文字、相邻变量挨在一起时分不开是谁。
          //
          // 左侧多补一个光标宽：Flutter 画光标是从光标位置往右铺的，光标停在
          // 变量前面时，右边缘到标签只剩「缝 - 光标宽」，停在后面时是满缝，看着
          // 一边近一边远。补上这段，两个方向量出来才是同一个距离。
          child: Padding(
            padding: const EdgeInsets.only(
              left: chipGap + cursorWidth,
              right: chipGap,
            ),
            // 标签不该抢走指针：点它等于点它旁边的文字，光标才跟着走。
            child: IgnorePointer(
              child: TVRuleChip(
                label: field.label,
                fontSize: 12,
                height: 20,
                padding: 6,
              ),
            ),
          ),
        ),
      );
    }
    flush();
    return TextSpan(style: style, children: spans);
  }
}
