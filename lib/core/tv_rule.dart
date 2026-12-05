import 'package:once_power/enmu/tv.dart';
import 'package:once_power/model/tv_rule.dart';

/// 没配模板时的默认写法：原文件名，等于不动名字。
const String defaultTVTemplate = '{fileName}';
const String defaultMovieTemplate = '{fileName}';

String defaultTVTemplateOf(TVRuleTarget target) =>
    target == TVRuleTarget.movie ? defaultMovieTemplate : defaultTVTemplate;

/// 存档里的模板；空白视为「没配」，回落到默认。
String tvTemplateOf(TVRuleTarget target, String stored) {
  final String trimmed = stored.trim();
  return trimmed.isEmpty ? defaultTVTemplateOf(target) : trimmed;
}

/// 模板里认得出的占位符。
final RegExp tvTemplateToken = RegExp(r'\{[A-Za-z]+\}');

/// 把模板里的 `{title}` 换成输入框用的单个标记字符。
///
/// 认不出的占位符（`{abc}` 这种手打错的）原样留着，当作普通文字。
String templateToText(String template) {
  final StringBuffer buffer = StringBuffer();
  int index = 0;
  for (final RegExpMatch match in tvTemplateToken.allMatches(template)) {
    final TVNameField? field = TVNameField.fromToken(
      match.group(0)!.substring(1, match.group(0)!.length - 1),
    );
    if (field == null) continue;
    buffer
      ..write(template.substring(index, match.start))
      ..write(field.glyph);
    index = match.end;
  }
  buffer.write(template.substring(index));
  return buffer.toString();
}

/// [templateToText] 的反向：把标记字符还原成 `{title}`，存进设置。
String textToTemplate(String text) {
  final StringBuffer buffer = StringBuffer();
  for (final int unit in text.codeUnits) {
    final String char = String.fromCharCode(unit);
    final TVNameField? field = TVNameField.fromGlyph(char);
    buffer.write(field == null ? char : field.placeholder);
  }
  return buffer.toString();
}

/// 把模板里的占位符换成真实值，再收拾掉「变量为空」留下的残渣。
///
/// 例如电影没查到年份时 `{title} ({year})` 会变成 `片名 ()`，这里把空括号、
/// 连续空白和挂在首尾的分隔符去掉，别让文件名多出这些痕迹。
String renderTVTemplate(String template, Map<TVNameField, String> values) {
  String result = template;
  for (final TVNameField field in TVNameField.values) {
    result = result.replaceAll(field.placeholder, values[field] ?? '');
  }
  return result
      .replaceAll(RegExp(r'\(\s*\)|\[\s*\]|【\s*】'), '')
      .replaceAll(RegExp(r'[ \t]{2,}'), ' ')
      .replaceAll(RegExp(r'^[\s\-_.·]+|[\s\-_.·]+$'), '')
      .trim();
}

/// 模板里有没有用到「得联网查到资料才有值」的变量。
///
/// 片名 / 原名 / 年份 / 集标题来自影视资料；文件名、宽、高、季、集
/// 都是本地就有的（宽高取自视频自身的 `visual`），没查资料也有值。
///
/// 配了这类变量、而这一组还没获取到资料时，新名字整条留空（见
/// `tvUpdateNameBy`）：宁可空着等资料，也别拼出个「只剩季号」的半成品名字。
bool tvTemplateNeedsInfo(String template) => _infoFields.any(
  (TVNameField field) => template.contains(field.placeholder),
);

const List<TVNameField> _infoFields = <TVNameField>[
  TVNameField.title,
  TVNameField.originalTitle,
  TVNameField.year,
  TVNameField.episodeTitle,
];

/// 季 / 集在文件名里的写法，按设置里的下拉（[TVNumberFormat]）拼出来。
///
/// 模板里只有「季」「集」两个变量，不再单独给一个 `S01E02`：要那种编号，把
/// 两个下拉都设成 `S01` / `E01` 这种补零带前缀的写法，再把两个变量挨着放，
/// 拼出来就是 `S01E02`。
///
/// 季的罗马数字走 [tvSeasonText]，这里只处理集和季共有的那三档。
///
/// [prefix] 是补零写法用的字母（季 `S`、集 `E`），[unit] 是中文序数的量词
/// （季 / 集）。
String tvNumberText(
  TVNumberFormat format,
  int number, {
  required String prefix,
  required String unit,
}) => switch (format) {
  TVNumberFormat.plain => '$number',
  TVNumberFormat.padded => '$prefix${number.toString().padLeft(2, '0')}',
  TVNumberFormat.ordinal => '第${tvChineseNumber(number)}$unit',
};

/// 季写进文件名：在 [tvNumberText] 之外多一档罗马数字（`I`、`II`）。
///
/// 集不走这里 —— 季有「第 II 季」这种写法习惯，集没有。
String tvSeasonText(TVSeasonFormat format, int season) {
  final TVNumberFormat? base = format.base;
  if (base == null) return tvRomanNumber(season);
  return tvNumberText(base, season, prefix: 'S', unit: '季');
}

/// 减法写法的罗马数字：`4` → `IV`、`9` → `IX`、`12` → `XII`。
///
/// 只给季用。1..3999 之外（季不会有）原样给数字，别拼出一长串 `M`。
String tvRomanNumber(int value) {
  if (value <= 0 || value > 3999) return '$value';
  const List<(int, String)> table = <(int, String)>[
    (1000, 'M'),
    (900, 'CM'),
    (500, 'D'),
    (400, 'CD'),
    (100, 'C'),
    (90, 'XC'),
    (50, 'L'),
    (40, 'XL'),
    (10, 'X'),
    (9, 'IX'),
    (5, 'V'),
    (4, 'IV'),
    (1, 'I'),
  ];
  final StringBuffer buffer = StringBuffer();
  int rest = value;
  for (final (int step, String roman) in table) {
    while (rest >= step) {
      buffer.write(roman);
      rest -= step;
    }
  }
  return buffer.toString();
}

const List<String> _cnDigits = <String>[
  '零',
  '一',
  '二',
  '三',
  '四',
  '五',
  '六',
  '七',
  '八',
  '九',
];
const List<String> _cnUnits = <String>['', '十', '百', '千'];

/// 阿拉伯数字转中文：`12` → `十二`，`105` → `一百零五`。
///
/// 只给 [TVNumberFormat.ordinal] 用：中文资源站习惯写「第十二集」，直译
/// `12集` 看着像半成品。上万（季 / 集不会有）不转，原样给数字。
String tvChineseNumber(int value) {
  if (value <= 0 || value > 9999) return '$value';
  final String digits = value.toString();
  final StringBuffer buffer = StringBuffer();
  bool pendingZero = false;
  for (int i = 0; i < digits.length; i++) {
    final int digit = digits.codeUnitAt(i) - 0x30;
    final int unit = digits.length - 1 - i;
    if (digit == 0) {
      // 中间的零攒着：末尾的零不写，中间连续几个零也只写一个。
      pendingZero = buffer.isNotEmpty;
      continue;
    }
    if (pendingZero) {
      buffer.write(_cnDigits[0]);
      pendingZero = false;
    }
    // 「十一」不写「一十」：只有十位上的 1 且前面什么都没有时省掉数字。
    if (!(digit == 1 && unit == 1 && buffer.isEmpty)) {
      buffer.write(_cnDigits[digit]);
    }
    buffer.write(_cnUnits[unit]);
  }
  return buffer.toString();
}
