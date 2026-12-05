import 'package:once_power/enmu/replace.dart';
import 'package:once_power/model/advance.dart';
import 'package:once_power/src/rust/api/simple.dart';

import 'advance.dart';

/// 替换模式。`value` 的两项是「匹配」和「修改」，各模式对它们的用法不同：
/// - enter：匹配 → 修改；
/// - part：按位置把若干个字符换成修改文本；
/// - format：匹配文本当目标长度，修改文本当填充字符；
/// - convert / swap：只用匹配文本之外的信息（大小写、分隔符）；
/// - inserter：修改文本作连接符，匹配文本不用。
String advanceReplaceName(AdvanceMenuReplace menu, String name) {
  switch (menu.mode) {
    case ReplaceMode.enter:
      return _replaceText(menu, name);
    case ReplaceMode.part:
      return _replaceRange(name, menu.start, menu.length, menu.modifyText);
    case ReplaceMode.format:
      return _format(menu, name);
    case ReplaceMode.convert:
      return _convert(menu.convertType, name);
    case ReplaceMode.swap:
      return _swap(menu.swap, name);
    case ReplaceMode.inserter:
      return splitWords(name).join(menu.wordSpacing);
  }
}

String _replaceText(AdvanceMenuReplace menu, String name) {
  final String match = menu.matchText;
  final String modify = menu.modifyText;
  if (match.isEmpty) return name;
  if (menu.useRegex) return _replaceByRegex(match, modify, name);
  return changeMatch(menu.match.content, menu.match, name, match, modify);
}

/// 正则替换。
///
/// 修改文本以 `:` 开头才按捕获组模板展开（`$1` / `$2`）；否则整段按字面替换。
/// 用半角冒号当哨兵是因为 Windows 文件名不能包含它 —— 用户不可能想写入
/// 一个带冒号的名字，所以不会和字面内容冲突；而 `$` 在文件名里合法，
/// 若按「有 `$` 就展开」处理，想替换成字面 `$` 的用户就没法表达了。
/// 全角 `：` 在文件名里合法，不当哨兵。
String _replaceByRegex(String pattern, String modify, String name) {
  try {
    final RegExp reg = RegExp(pattern);
    if (!modify.startsWith(':')) return name.replaceAll(reg, modify);
    final String template = modify.substring(1);
    return name.replaceAllMapped(reg, (Match match) {
      String result = template;
      // 从大到小替换：先处理 $10 再处理 $1，否则 $10 会被拆成 $1 + "0"。
      for (int i = match.groupCount; i >= 1; i--) {
        result = result.replaceAll('\$$i', match.group(i) ?? '');
      }
      return result;
    });
  } on FormatException {
    return name;
  }
}

/// 从第 [start] 个字符（1 起）开始，把 [length] 个字符换成 [value]。
String _replaceRange(String name, int start, int length, String value) {
  final List<String> chars = advanceChars(name);
  final int from = (start - 1).clamp(0, chars.length);
  final int to = (from + length.clamp(0, chars.length)).clamp(
    from,
    chars.length,
  );
  chars.replaceRange(from, to, advanceChars(value));
  return chars.join();
}

/// 长度不足时补 [menu.modifyText]，超出时截断到 [menu.matchText] 指定的长度。
///
/// 旧版在「匹配框不是数字」时用 `substring(0, null)` 直接崩掉，这里统一
/// `int.tryParse` 失败就按文本长度算。
String _format(AdvanceMenuReplace menu, String name) {
  final String lengthText = menu.matchText.trim();
  final int length = lengthText.isEmpty
      ? 0
      : int.tryParse(lengthText) ?? advanceChars(lengthText).length;
  if (length <= 0) return name;

  final List<String> chars = advanceChars(name);
  if (chars.length > length) return chars.take(length).join();
  if (chars.length == length) return name;

  final String fill = menu.modifyText;
  if (fill.isEmpty) return name;
  return menu.fillPosition.isFront
      ? name.padLeft(length, fill)
      : name.padRight(length, fill);
}

String _convert(ConvertType type, String name) {
  switch (type) {
    case ConvertType.uppercase:
      return name.toUpperCase();
    case ConvertType.lowercase:
      return name.toLowerCase();
    case ConvertType.toggleCase:
      final StringBuffer buffer = StringBuffer();
      for (final String char in advanceChars(name)) {
        final String upper = char.toUpperCase();
        final String lower = char.toLowerCase();
        // 没有大小写区分的字符（数字、汉字）原样保留。
        if (upper == lower) {
          buffer.write(char);
        } else {
          buffer.write(char == upper ? lower : upper);
        }
      }
      return buffer.toString();
    case ConvertType.traditional:
      return simplifiedToTraditional(text: name);
    case ConvertType.simplified:
      return traditionalToSimplified(text: name);
  }
}

String _swap(AdvanceSwap swap, String name) {
  switch (swap.type) {
    case SwapType.reverse:
      return advanceChars(name).reversed.join();
    case SwapType.custom:
      // 按分隔符切段，把第 index 段移到前面（或只和相邻一段互换）。
      final String separator = swap.separator;
      if (separator.isEmpty) return name;
      final List<String> parts = name.split(separator);
      final int index = swap.index;
      // index 是「从哪一段切开」，1 起且必须真的能切出两段。
      if (parts.length < 2 || index < 1 || index >= parts.length) return name;
      if (swap.all) {
        return <String>[
          ...parts.sublist(index),
          ...parts.sublist(0, index),
        ].join(separator);
      }
      // 只换相邻两段时，index 指向的段和它前面那段互换。
      final String temp = parts[index - 1];
      parts[index - 1] = parts[index];
      parts[index] = temp;
      return parts.join(separator);
  }
}

final RegExp _upperCase = RegExp(r'^\p{Lu}$', unicode: true);

/// 按大写字母把驼峰名切成单词：`iPhone13Pro` → `i / Phone13 / Pro`。
///
/// 旧版只认 ASCII 大写（65–90），`Ä` 之类的首字母切不开；这里用 `\p{Lu}`。
List<String> splitWords(String name) {
  final List<String> chars = advanceChars(name);
  final List<int> indices = <int>[
    for (int i = 0; i < chars.length; i++)
      if (_upperCase.hasMatch(chars[i])) i,
  ];
  if (indices.isEmpty) return <String>[name];

  final List<String> result = <String>[];
  // 第一个大写之前的部分单独算一段（`aBC` 里的 `a`）。
  if (indices.first > 0) result.add(chars.sublist(0, indices.first).join());
  for (int i = 0; i < indices.length; i++) {
    final int start = indices[i];
    final int end = i < indices.length - 1 ? indices[i + 1] : chars.length;
    result.add(chars.sublist(start, end).join());
  }
  return result;
}
