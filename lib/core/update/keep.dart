import 'package:once_power/enmu/match.dart';
import 'package:once_power/model/rename.dart';

/// 保留模式：按长度截取 / 按字符类型过滤 / 固定文本 / 只留匹配内容。
///
/// 纯函数：状态、区间、预编译的正则都由 `normal.dart` 传进来，
/// 这样这一层不依赖 riverpod，也能直接单测。
///
/// 返回空串是合法结果：保留模式的语义就是「只留下指定的内容」，
/// 什么都没指定（匹配框为空）时自然什么都不留。执行重命名时再跳过空名即可。
String keepName(
  String name,
  NormalInfo info,
  RegExp? strip,
  RegExp? matcher,
  int start,
  int end,
) {
  if (info.isLength) return name.substring(start, end);
  if (strip != null) return name.replaceAll(strip, '');
  if (info.modify.isNotEmpty) return info.modify;
  // 匹配框为空 = 没有要保留的内容。`normal.dart` 在 match 为空时不会编译
  // matcher（`RegExp('')` 会在每个字符之间都命中），所以这里两种判断等价，
  // 用 info.match 写更直观。
  if (info.match.isEmpty) return '';
  return matchedText(name, matcher);
}

/// 把命中的文本按出现顺序拼起来。
///
/// [matcher] 为 null 表示匹配框是空的：没有任何要保留的内容，返回空串。
/// （旧版用 `RegExp('')` 拼，每两个字符之间都命中一次，结果同样是空，
/// 但那是「空正则恰好匹配所有位置」的副作用，这里直接写清楚。）
String matchedText(String text, RegExp? matcher) {
  if (matcher == null) return '';
  final StringBuffer buffer = StringBuffer();
  for (final RegExpMatch match in matcher.allMatches(text)) {
    buffer.write(match[0]);
  }
  return buffer.toString();
}

/// 按「要保留的类型」拼出「要删除」的字符类；返回 null 表示不过滤。
///
/// 勾选 = 保留，未勾选 = 删除（与旧版 `reserveTypeString` 一致）。
/// 之所以由外面算一次、传进 [keepName]，是因为旧版在每个文件里重新
/// `RegExp(...)` 一次，几万个文件就是几万次编译。
RegExp? keepStripPattern(Set<KeepType> keep) {
  if (keep.isEmpty) return null;
  final StringBuffer pattern = StringBuffer('[');
  if (!keep.contains(KeepType.lowercaseLetter)) pattern.write('a-z');
  if (!keep.contains(KeepType.capitalLetter)) pattern.write('A-Z');
  if (!keep.contains(KeepType.digit)) pattern.write('0-9');
  // 中文、日文、朝鲜文、藏文
  if (!keep.contains(KeepType.nonLetter)) {
    pattern.write(r'\u4e00-\u9fff\u3040-\u309f\u30a0-\u30ff\uac00-\ud7af');
    pattern.write(r'\u0f00-\u0fff');
  }
  if (!keep.contains(KeepType.punctuation)) {
    for (final String char in _punctuation) {
      pattern.write(_classEscape(char));
    }
  }
  pattern.write(']');
  return RegExp(pattern.toString());
}

/// 半角 + 全角标点。旧版是手写字符类，`-` 没转义会意外变成区间
/// （`,` 到 `.`），这里逐字符转义，且去重。
final Set<String> _punctuation = <String>{
  for (final int rune in _punctuationRaw.runes) String.fromCharCode(rune),
};

const String _punctuationRaw =
    r'''!"#$%&'()*+,-./:;<=>?@[\]^_`{|}~'''
    '～~ ！，。？：；、（）【】《》「」『』…·—×÷±=≠≈∞π√°℃‰€£¥'
    '★☆○●◎◇◆□■△▲▽▼→←↑↓↔〓＃＆※＠♂♀♪♭♯卐卍‘’“”';

/// 字符类里 `RegExp.escape` 不管的四个字符要自己补反斜杠。
String _classEscape(String char) {
  if (char == ']' || char == '^' || char == '-' || char == r'\') {
    return '\\$char';
  }
  return RegExp.escape(char);
}
