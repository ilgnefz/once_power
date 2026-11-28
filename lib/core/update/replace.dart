import 'dart:math' as math;

import 'package:once_power/enmu/match.dart';
import 'package:once_power/model/rename.dart';

/// 替换模式：把匹配到的内容换成修改框里的文本。
///
/// [types] 的语义（和旧版一致，只是写清楚了）：
/// - 只勾「匹配」→ 把**所有**命中替换成修改内容；
/// - 勾了「之前 / 之后 / 中间」时，「匹配」表示**连匹配文本一起**换掉，
///   不勾则匹配文本会保留在修改内容旁边；
/// - 多个位置类型可以叠加，按 之前 → 之后 → 中间 的顺序依次作用。
///
/// [matcher] 是 `RegExp.escape(match)` 编译好的字面量正则，由 `normal.dart`
/// 每次重算只编译一次 —— 旧版在每个文件、每个分支里都 `RegExp(...)` 新建。
/// [start] / [end] 是「按长度」模式下算好的区间，非长度模式传 0 即可。
String replaceName(
  String name,
  NormalInfo info,
  Set<ReplaceType> types,
  RegExp matcher,
  int start,
  int end,
) {
  final String match = info.match;
  // 空匹配必须挡掉：`replaceAll('', x)` 会在每个字符之间插入 x，
  // 匹配框刚启动时是空串，不挡的话一拖文件就把所有名字改花。
  if (match.isEmpty) return name;

  final String modify = info.modify;
  final bool withMatch = types.contains(ReplaceType.match);

  // 只勾「匹配」= 整体替换。
  if (withMatch && types.length == 1) {
    if (info.isLength) {
      return name.substring(0, start) + modify + name.substring(end);
    }
    return name.replaceAll(matcher, modify);
  }

  final List<String> parts = match
      .trim()
      .split(' ')
      .where((String part) => part.isNotEmpty)
      .toList();
  // 长度模式里「1 5」是两个位置，「5」是一个：单个数字时 之前/之后 的
  // 边界算法不一样（旧版也一样）。
  final bool single = parts.length == 1 && int.tryParse(parts.first) != null;
  final bool positive = single && int.parse(parts.first) > 0;

  // 之前的
  if (types.contains(ReplaceType.front)) {
    if (info.isLength) {
      int cut;
      if (single) {
        cut = positive ? end : start;
        if (withMatch) cut += 1;
      } else {
        cut = math.max(start, end) - (withMatch ? 0 : 1);
      }
      cut = cut.clamp(0, name.length);
      name = modify + name.substring(cut);
    } else {
      final int index = _lastIndex(name, matcher);
      if (index != -1) {
        final int from = withMatch ? index + match.length : index;
        name = modify + name.substring(from);
      }
    }
  }

  // 之后的
  if (types.contains(ReplaceType.behind)) {
    if (info.isLength) {
      int cut = single ? (positive ? end : start + 1) : end;
      if (withMatch) cut -= 1;
      cut = cut.clamp(0, name.length);
      name = name.substring(0, cut) + modify;
    } else {
      final int index = _firstIndex(name, matcher);
      if (index != -1) {
        final int to = withMatch ? index : index + match.length;
        name = name.substring(0, to) + modify;
      }
    }
  }

  // 中间的
  if (types.contains(ReplaceType.between)) {
    if (info.isLength) {
      if (!single) {
        final int from = (withMatch ? start : start + 1).clamp(0, name.length);
        final int to = (withMatch ? end : end - 1).clamp(0, name.length);
        if (to >= from) {
          name = name.substring(0, from) + modify + name.substring(to);
        }
      }
    } else {
      final int first = _firstIndex(name, matcher);
      final int last = _lastIndex(name, matcher);
      if (first != -1 && first != last) {
        // 旧版这里 ±1 的方向反了（勾了「匹配」反而多留一个字符），
        // 现在是：勾「匹配」→ 连首尾两个匹配一起换；不勾 → 两个匹配都留下。
        final int head = withMatch ? first : first + match.length;
        final int tail = withMatch ? last + match.length : last;
        name = name.substring(0, head) + modify + name.substring(tail);
      }
    }
  }

  return name;
}

int _firstIndex(String text, RegExp matcher) =>
    matcher.firstMatch(text)?.start ?? -1;

int _lastIndex(String text, RegExp matcher) {
  int index = -1;
  for (final RegExpMatch found in matcher.allMatches(text)) {
    index = found.start;
  }
  return index;
}
