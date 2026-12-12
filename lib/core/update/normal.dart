import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/enmu/app.dart';
import 'package:once_power/enmu/date.dart';
import 'package:once_power/enmu/match.dart';
import 'package:once_power/model/rename.dart';
import 'package:once_power/provider/file.dart';
// input.dart 里的 notifier 也叫 Match，不 hide 会遮住 dart:core 的 Match。
import 'package:once_power/provider/input.dart' hide Match;
import 'package:once_power/provider/switch.dart';
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/provider/upload.dart';
import 'package:once_power/provider/value.dart';
import 'package:once_power/src/rust/api/model.dart';

import 'keep.dart';
import 'replace.dart';

/// 普通模式（替换 / 保留）的统一入口：读一次状态 → 纯计算 → 一次写回。
///
/// 与旧版 `normalUpdateName` 的差别都在这一层：
/// - 旧版在 for 循环里 `ref.watch`（日期位数、前缀位数、序号起始…），
///   几万个文件就是几万次 provider 查找；这里开头一次性读成局部变量。
/// - 旧版逐条 `updateNewName` / `updateNewExtension`，每次都整表复制并通知
///   监听者（O(n²)），同一个文件还常被写两遍；这里算完一次性写回。
/// - 旧版用 `Map<String, dynamic>` 嵌套 + `files.indexOf(file)` 算分类序号，
///   组内线性查找；这里用 `Map<String, int>` 计数器，O(1)。
void normalUpdateBy(ProviderContainer container) {
  final List<FileInfo> files = container.read(sortListProvider);
  if (files.isEmpty) return;

  final bool isReplace = container.read(currentModeProvider).isReplace;
  final NormalInfo info = NormalInfo(
    match: container.read(matchProvider),
    modify: container.read(modifyProvider),
    isLength: container.read(isInputLengthProvider),
    ignoreCase: container.read(isIgnoreCaseProvider),
  );
  // 匹配文本按「字面量」处理（不用正则语义），大小写由忽略大小写开关决定。
  // 只编译一次：旧版在每个文件、每个位置分支里都新建一个 RegExp。
  final RegExp? matcher = info.match.isEmpty
      ? null
      : RegExp(RegExp.escape(info.match), caseSensitive: !info.ignoreCase);
  final Set<ReplaceType> replaceTypes = container.read(
    selectedReplaceTypeProvider,
  );
  final Set<KeepType> keepTypes = container.read(selectedKeepTypeProvider);
  // 保留模式的「删除字符类」是纯函数：按勾选类型只编译一次，
  // 旧版是在每个文件里重建 RegExp。
  final RegExp? strip = isReplace ? null : keepStripPattern(keepTypes);

  final bool dateRename = container.read(isDateRenameProvider);
  final int dateDigits = container.read(dateDigitsProvider);
  final DateType dateType = container.read(currentDateProvider);

  final bool groupByType = container.read(isCaseTypeProvider);
  final bool groupByExt = container.read(isCaseExtensionProvider);

  final bool extRename = container.read(isModifyExtensionProvider);
  final String newExt = container.read(extensionProvider);

  final _Affix prefix = _Affix(
    text: container.read(prefixProvider),
    digits: container.read(prefixDigitsProvider),
    start: container.read(prefixStartProvider),
    swap: container.read(isSwapPrefixProvider),
    items: container.read(prefixUploadMarkProvider)?.items ?? const <String>[],
    cycle: container.read(isCyclePrefixProvider),
  );
  final _Affix suffix = _Affix(
    text: container.read(suffixProvider),
    digits: container.read(suffixDigitsProvider),
    start: container.read(suffixStartProvider),
    swap: container.read(isSwapSuffixProvider),
    items: container.read(suffixUploadMarkProvider)?.items ?? const <String>[],
    cycle: container.read(isCycleSuffixProvider),
  );

  final Map<String, String> names = <String, String>{};
  final Map<String, String> exts = <String, String>{};
  // 分类序号：同一组内从 0 递增。分组维度按「日期 / 类型 / 后缀名」组合，
  // 一个都没开时走全局递增的 serial。
  final Map<String, int> counters = <String, int>{};
  int serial = 0;

  for (final FileInfo file in files) {
    if (!file.checked) {
      // 没勾选 = 保持原样。只记和当前值不一样的条目：几万条里大多没变时，
      // 下面那次写回会整表复制并通知所有监听者重建，能省就省。
      if (file.newName != file.name) names[file.id] = file.name;
      if (file.newExt != file.ext) exts[file.id] = file.ext;
      continue;
    }

    final (int start, int end) = info.isLength
        ? lengthRange(info.match, file.name.length)
        : (0, 0);

    final String date = dateRename
        ? dateName(dateOf(dateType, file), dateDigits)
        : '';
    final String base;
    if (dateRename) {
      base = date;
    } else if (isReplace) {
      // matcher 为 null 只可能是匹配框为空，replaceName 会原样返回。
      base = matcher == null
          ? file.name
          : replaceName(file.name, info, replaceTypes, matcher, start, end);
    } else {
      base = keepName(file.name, info, strip, matcher, start, end);
    }

    final int index = _nextIndex(
      file: file,
      date: date,
      dateRename: dateRename,
      groupByType: groupByType,
      groupByExt: groupByExt,
      counters: counters,
      fallback: serial,
    );

    // 空名是合法结果（保留模式没填匹配、替换把内容全删掉…），
    // 这里不做兜底：列表照实显示空名，执行重命名时再跳过这类文件
    // （见 core/rename.dart）。
    final String name = sanitizeName(
      prefix.at(index) + base + suffix.at(index),
    );

    // 同上：结果和现在一样就不写。面板什么都没设时（读入后 newName 就是
    // 原名）这里一张表都是空的，`updateRenamed` 直接跳过整表重建。
    if (name != file.newName) names[file.id] = name;
    final String ext = extRename ? newExt : file.ext;
    if (ext != file.newExt) exts[file.id] = ext;
    serial++;
  }

  container
      .read(fileListProvider.notifier)
      .updateRenamed(names: names, exts: exts);
}

/// 当前文件该用的序号。
///
/// 开了分类就是「组内第几个」，否则就是全局的 [fallback]。
int _nextIndex({
  required FileInfo file,
  required String date,
  required bool dateRename,
  required bool groupByType,
  required bool groupByExt,
  required Map<String, int> counters,
  required int fallback,
}) {
  if (!dateRename && !groupByType && !groupByExt) return fallback;
  // 用 \u0000 分隔，免得「日期 2024 + 类型 image」和「日期 2024i + …」撞车。
  final String key = <String>[
    if (dateRename) date,
    if (groupByType) file.fileType.name,
    if (groupByExt) file.ext,
  ].join('\u0000');
  final int index = counters[key] ?? 0;
  counters[key] = index + 1;
  return index;
}

/// 「按长度」输入框 → `[start, end)` 区间。
///
/// `5` 取前 5 个字符；`-5` 取后 5 个；`2 5` 取第 2~5 个；`-5 -2` 取倒数
/// 第 5~2 个；不是数字时按匹配文本自身的长度取前面几位（旧版行为）。
/// 结果一律夹进合法区间：`substring` 越界会抛异常，一次就中断整个重命名。
(int, int) lengthRange(String match, int nameLength) {
  final List<String> parts = match
      .trim()
      .split(' ')
      .where((String part) => part.isNotEmpty)
      .toList();
  final bool isDigits =
      parts.isNotEmpty &&
      parts.every((String part) => int.tryParse(part) != null);
  int start = 0;
  int end = 0;
  if (isDigits) {
    final int first = int.parse(parts.first);
    if (parts.length == 1) {
      if (first > 0) {
        end = first;
      } else if (first < 0) {
        start = nameLength + first;
        end = nameLength;
      }
    } else {
      final int last = int.parse(parts.last);
      if (first > 0) {
        start = first - 1;
      } else if (first < 0) {
        start = nameLength + first;
      }
      if (last > 0) {
        end = last;
      } else if (last < 0) {
        end = nameLength + last + 1;
      }
    }
  } else {
    end = match.length;
  }
  start = start.clamp(0, nameLength);
  end = end.clamp(0, nameLength);
  if (end < start) start = 0;
  return (start, end);
}

/// 文件在指定「来源」下的时间。
///
/// EXIF 拍摄时间是相机的墙上时间，Rust 侧按 UTC 编码，所以取回来也按 UTC
/// 取字段，否则会差几个时区。
DateTime? dateOf(DateType type, FileInfo file) {
  final DateTime? created = _toDate(file.created?.toInt());
  final DateTime? modified = _toDate(file.modified?.toInt());
  final DateTime? accessed = _toDate(file.accessed?.toInt());
  final DateTime? captured = _toDate(_capture(file), utc: true);
  switch (type) {
    case DateType.created:
      return created;
    case DateType.modified:
      return modified;
    case DateType.accessed:
      return accessed;
    case DateType.exif:
      return captured;
    case DateType.earliest:
      return _foldDate(<DateTime?>[created, modified, accessed, captured]);
    case DateType.latest:
      return _foldDate(<DateTime?>[
        created,
        modified,
        accessed,
        captured,
      ], latest: true);
  }
}

/// 日期 → 文件名片段。`digits` 是总位数：8 = `yyyyMMdd`，14 = 到秒。
String dateName(DateTime? date, int digits) {
  if (date == null) return '';
  final String raw = compactDateTime(date);
  if (digits >= raw.length) return raw;
  return raw.substring(0, digits < 0 ? 0 : digits);
}

/// `2026-11-28 15:04:54` → `20261128150454`
String compactDateTime(DateTime time) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${time.year}${two(time.month)}${two(time.day)}'
      '${two(time.hour)}${two(time.minute)}${two(time.second)}';
}

final RegExp _forbidden = RegExp(r'[<>:"/\\|?*]');

const Map<String, String> _forbiddenMapping = <String, String>{
  '<': '[',
  '>': ']',
  ':': '-',
  '"': "'",
  '/': '&',
  '\\': '&',
  '|': '&',
  '?': '',
  '*': '',
};

/// Windows 文件名非法字符 → 可读替代。
///
/// 旧版是 9 次 `replaceAll` 串起来，每个文件都跑一遍；这里一次替换，
/// 名字本来就干净时连替换都不做。
String sanitizeName(String name) {
  if (!_forbidden.hasMatch(name)) return name;
  return name.replaceAllMapped(
    _forbidden,
    (Match match) => _forbiddenMapping[match[0]] ?? '',
  );
}

DateTime? _toDate(int? milliseconds, {bool utc = false}) {
  if (milliseconds == null) return null;
  return DateTime.fromMillisecondsSinceEpoch(milliseconds, isUtc: utc);
}

int? _capture(FileInfo file) {
  final MetaInfo? meta = file.meta;
  if (meta is MetaInfo_Photo) return meta.photo.capture?.toInt();
  if (meta is MetaInfo_Video) return meta.video.capture?.toInt();
  return null;
}

/// null 会被跳过；[latest] 取最晚，否则取最早。
DateTime? _foldDate(List<DateTime?> values, {bool latest = false}) {
  DateTime? result;
  for (final DateTime? value in values) {
    if (value == null) continue;
    if (result == null) {
      result = value;
      continue;
    }
    final bool replace = latest
        ? value.isAfter(result)
        : value.isBefore(result);
    if (replace) result = value;
  }
  return result;
}

/// 前 / 后缀：上传的 txt 列表 + 输入框文字 + 序号。
class _Affix {
  const _Affix({
    required this.text,
    required this.digits,
    required this.start,
    required this.swap,
    required this.items,
    required this.cycle,
  });

  final String text;
  final int digits;
  final int start;
  final bool swap;

  /// 上传 txt 拆出来的列表：按序号取用，用完后是否从头再来由 [cycle] 决定。
  final List<String> items;
  final bool cycle;

  String at(int index) {
    // 旧版顺序：列表值 + 手输文字，再按 swap 决定序号摆前还是摆后。
    final String base = '${_uploaded(index)}$text';
    if (digits <= 0) return base;
    final String serial = (start + index).toString().padLeft(digits, '0');
    return swap ? serial + base : base + serial;
  }

  String _uploaded(int index) {
    if (items.isEmpty) return '';
    if (cycle) return items[index % items.length];
    return index < items.length ? items[index] : '';
  }
}
