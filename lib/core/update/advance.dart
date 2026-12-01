import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/enmu/add.dart';
import 'package:once_power/enmu/advance.dart';
import 'package:once_power/model/advance.dart';
import 'package:once_power/provider/address.dart';
import 'package:once_power/provider/advance.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/src/rust/api/model.dart';

import 'advance_add.dart';
import 'advance_delete.dart';
import 'advance_replace.dart';
import 'normal.dart';

/// 高级模式的统一入口：读一次菜单 → 逐个文件按菜单顺序套用 → 一次写回。
///
/// 与旧版 `advanceUpdateName` 的差别集中在「序号」和「写回」：
/// - 旧版把 `classifyMap` 做成嵌套 Map + `files.indexOf` 线性查找，几万个文件
///   会退化成 O(n²)；这里每组一个计数器，O(1)。
/// - 旧版每处理一个菜单就 `updateNewName` + `updateNewExtension`，两次整表
///   复制并通知监听者；这里算完一次写回。
/// - 序号按「菜单 + 分组维度 + 分组值」计数，避免两个菜单恰好用同一个值
///   （比如类型是「图片」、分组也叫「图片」）时互相串号。
void advanceUpdateBy(ProviderContainer container) {
  final List<FileInfo> files = container.read(sortListProvider);
  if (files.isEmpty) return;

  final List<AdvanceMenuModel> menus = <AdvanceMenuModel>[
    for (final AdvanceMenuModel menu in container.read(advanceMenuListProvider))
      if (menu.checked) menu,
  ];

  final Map<String, String> names = <String, String>{};
  final Map<String, String> exts = <String, String>{};
  final _AddIndexer indexer = _AddIndexer();
  int serial = 0;

  for (final FileInfo file in files) {
    if (!file.checked) {
      names[file.id] = file.name;
      exts[file.id] = file.ext;
      continue;
    }

    String name = file.name;
    String ext = file.ext;
    for (final AdvanceMenuModel menu in menus) {
      if (!menu.matchesGroup(file.group)) continue;
      switch (menu) {
        case final AdvanceMenuDelete deleteMenu:
          (name, ext) = advanceDeleteName(deleteMenu, file, name, ext);
        case final AdvanceMenuAdd addMenu:
          (name, ext) = advanceAddName(
            addMenu,
            file,
            indexer.next(addMenu, file, serial),
            name,
            ext,
          );
        case final AdvanceMenuReplace replaceMenu:
          name = advanceReplaceName(replaceMenu, name);
          // 「同时改后缀」时，同一套规则再作用一次。
          if (replaceMenu.matchExtension) {
            ext = advanceReplaceName(replaceMenu, ext);
          }
      }
    }

    // 删字符、插元数据都可能带出 `:` `/` 这类非法字符，统一兜一次底。
    names[file.id] = sanitizeName(name);
    exts[file.id] = ext;
    serial++;
  }

  container
      .read(fileListProvider.notifier)
      .updateRenamed(names: names, exts: exts);

  // 名字里用到「位置」时，顺手把没查过的坐标排上队（按坐标去重、串行请求）。
  // 名字要稳定：这次是经纬度、下次变成中文地址的话，用户根本分不清哪个是
  // 最终结果。查完由 addressLookupProvider 重算一遍名字。
  final bool usesLocation = menus.any(
    (AdvanceMenuModel menu) =>
        menu is AdvanceMenuAdd &&
        menu.mode == AddMode.meta &&
        menu.meta.type == MetaDataType.location,
  );
  if (usesLocation) {
    container.read(addressLookupProvider.notifier).requestAll(files);
  }
}

/// 序号分配：`IndexRule.none` 时就是「第几个勾选文件」，否则每组各数一份。
class _AddIndexer {
  final Map<String, int> _counters = <String, int>{};

  int next(AdvanceMenuAdd menu, FileInfo file, int serial) {
    final IndexRule rule = menu.index.rule;
    if (rule.isNone) return serial;
    // 用 \u0000 分隔，免得「日期 2024 + 类型 image」和「日期 2024i + 类型 mage」撞车。
    final String key = <String>[
      menu.id,
      rule.name,
      switch (rule) {
        IndexRule.none => '',
        IndexRule.file => file.fileType.name,
        IndexRule.extension => file.ext,
        IndexRule.date => dateName(dateOf(menu.index.dateType, file), 8),
        IndexRule.folder => file.folder,
        IndexRule.group => file.group,
      },
    ].join('\u0000');
    final int index = _counters[key] ?? 0;
    _counters[key] = index + 1;
    return index;
  }
}

/// 按「第几个匹配」和「匹配的哪个位置」删 / 替换。
///
/// 位置语义（与旧版一致）：
/// - `self`：只动匹配文本本身；
/// - `front`：把匹配**前面**的 N 个字符连同匹配一起换成 [replace]；
/// - `behind`：把匹配**后面**的 N 个字符连同匹配一起换成 [replace]。
///
/// [name] 按 `value` 切开再拼回去，等于在不碰匹配本身的前提下改写相邻文本。
String changeMatch(
  MatchContent content,
  AdvanceMatch match,
  String name,
  String value,
  String replace,
) {
  // 空匹配时 `split('')` 会把名字拆成单个字符，直接挡掉。
  if (value.isEmpty) return name;
  final List<String> parts = name.split(value);
  if (parts.length == 1) return name;
  return switch (content) {
    MatchContent.number => _changeSingle(match, parts, name, value, replace),
    MatchContent.last => _changeSingle(
      match,
      parts,
      name,
      value,
      replace,
      last: true,
    ),
    MatchContent.all => _changeAll(match, name, value, replace),
  };
}

String _changeSingle(
  AdvanceMatch match,
  List<String> parts,
  String name,
  String value,
  String replace, {
  bool last = false,
}) {
  // 第 N 个匹配：parts[N-1] 是它前面的文本，parts[N] 是它后面的文本。
  final int at = last ? parts.length - 1 : match.contentIndex;
  if (at < 1 || at >= parts.length) return name;

  final List<String> before = parts.sublist(0, at);
  final List<String> after = parts.sublist(at);

  switch (match.position) {
    case MatchPosition.self:
      return before.join(value) + replace + after.join(value);
    case MatchPosition.front:
      final int front = match.frontIndex;
      final String tail = before.last;
      before[before.length - 1] = front >= tail.length
          ? replace
          : tail.substring(0, tail.length - front) + replace;
      before.addAll(after);
      // join 会把 value 补回各段之间，匹配文本得以保留。
      return before.join(value);
    case MatchPosition.behind:
      final int behind = match.behindIndex;
      final String head = after.first;
      after[0] = behind >= head.length
          ? replace
          : replace + head.substring(behind);
      before.addAll(after);
      return before.join(value);
  }
}

String _changeAll(
  AdvanceMatch match,
  String name,
  String value,
  String replace,
) {
  final List<String> parts = name.split(value);
  switch (match.position) {
    case MatchPosition.self:
      return parts.join(replace);
    case MatchPosition.front:
      // 最后一段后面没有匹配，不处理。
      for (int i = 0; i < parts.length - 1; i++) {
        final String part = parts[i];
        parts[i] = match.frontIndex >= part.length
            ? replace
            : part.substring(0, part.length - match.frontIndex) + replace;
      }
      return parts.join(value);
    case MatchPosition.behind:
      // 第一段前面没有匹配。
      for (int i = 1; i < parts.length; i++) {
        final String part = parts[i];
        parts[i] = match.behindIndex >= part.length
            ? replace
            : replace + part.substring(match.behindIndex);
      }
      return parts.join(value);
  }
}

/// 按 rune 拆成字符列表：所有「第几个字符」都按这个数，免得把一个 emoji
/// 的代理对当成两个字符切坏。
List<String> advanceChars(String text) => <String>[
  for (final int rune in text.runes) String.fromCharCode(rune),
];
