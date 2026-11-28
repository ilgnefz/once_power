import 'package:once_power/enmu/delete.dart';
import 'package:once_power/enmu/file.dart' as ui;
import 'package:once_power/model/advance.dart';
import 'package:once_power/src/rust/api/model.dart';

import 'advance.dart';

/// 删除模式。返回新的「名称 + 后缀」——删后缀也要能改到 ext。
(String, String) advanceDeleteName(
  AdvanceMenuDelete menu,
  FileInfo file,
  String name,
  String ext,
) {
  switch (menu.mode) {
    case DeleteMode.extension:
      return (name, _deleteExtension(menu, file, ext));
    case DeleteMode.enter:
      if (menu.value.isEmpty) return (name, ext);
      if (menu.useRegex) return (_removeByRegex(menu.value, name), ext);
      return (
        changeMatch(menu.match.content, menu.match, name, menu.value, ''),
        ext,
      );
    case DeleteMode.part:
      return (_removeRange(name, menu.start, menu.length), ext);
    case DeleteMode.type:
      return (_stripTypes(name, menu.deleteTypes), ext);
  }
}

/// 删后缀。`type` / `input` 不匹配时原样保留，不然一个菜单会把所有文件的后缀
/// 都抹掉。
String _deleteExtension(AdvanceMenuDelete menu, FileInfo file, String ext) {
  if (ext.isEmpty) return ext;
  switch (menu.extensionType) {
    case DeleteExtensionType.all:
      return '';
    case DeleteExtensionType.type:
      return _sameType(menu.fileType, file.fileType) ? '' : ext;
    case DeleteExtensionType.input:
      final String target = menu.extension.trim().replaceFirst('.', '');
      if (target.isEmpty) return ext;
      return ext.toLowerCase() == target.toLowerCase() ? '' : ext;
  }
}

/// UI 的分类枚举和 Rust 侧不是同一个类型，取值也有一个对不上（`doc` / `document`），
/// 只能按名字翻译。
bool _sameType(ui.FileType target, FileType actual) => switch (target) {
  ui.FileType.doc => actual == FileType.document,
  ui.FileType.image => actual == FileType.image,
  ui.FileType.video => actual == FileType.video,
  ui.FileType.audio => actual == FileType.audio,
  ui.FileType.archive => actual == FileType.archive,
  ui.FileType.folder => actual == FileType.folder,
  ui.FileType.other => actual == FileType.other,
};

/// 用户输入的正则可能是错的（少个括号之类）。一条菜单写错不该让整批文件
/// 卡住，这里退回原文，让用户看到「没生效」再去改。
String _removeByRegex(String pattern, String name) {
  try {
    return name.replaceAll(RegExp(pattern), '');
  } on FormatException {
    return name;
  }
}

/// 从第 [start] 个字符（1 起）开始删 [length] 个。按 rune 数，避免拆坏 emoji。
String _removeRange(String name, int start, int length) {
  if (name.isEmpty || length <= 0) return name;
  final List<String> chars = advanceChars(name);
  final int from = (start - 1).clamp(0, chars.length);
  final int to = (from + length).clamp(from, chars.length);
  chars.removeRange(from, to);
  return chars.join();
}

/// 按字符类型删除。
///
/// 一次 `replaceAll` 搞定，旧版是按类型串了 6 次 `replaceAll`。字符类用
/// Unicode 属性而不是各语言的枚举列表：`\p{Lu}` 能同时覆盖 `A` 和 `Ä`，
/// 标点用 `\p{P}\p{S}` 也不必再维护那串上百个符号。
String _stripTypes(String name, Set<DeleteType> types) {
  if (types.isEmpty || name.isEmpty) return name;
  return name.replaceAll(_typePattern(types), '');
}

final Map<String, RegExp> _typePatterns = <String, RegExp>{};

RegExp _typePattern(Set<DeleteType> types) {
  // 类型集合只有 2^6 种组合，缓存下来后整批文件共用同一个正则。
  final String key = <String>[
    for (final DeleteType type in DeleteType.values)
      if (types.contains(type)) type.index.toString(),
  ].join(',');
  final RegExp? cached = _typePatterns[key];
  if (cached != null) return cached;

  final List<String> classes = <String>[
    if (types.contains(DeleteType.digit)) r'\p{Nd}',
    if (types.contains(DeleteType.capital)) r'\p{Lu}',
    if (types.contains(DeleteType.lowercase)) r'\p{Ll}',
    // 「非字母」沿用旧版口径：只删汉字 / 假名 / 谚文，其它文字不动。
    if (types.contains(DeleteType.nonLetter))
      r'\u3400-\u4DBF\u4E00-\u9FFF\u3040-\u30FF\uAC00-\uD7AF\u0F00-\u0FFF',
    if (types.contains(DeleteType.punctuation)) r'\p{P}\p{S}',
    if (types.contains(DeleteType.space)) r'\s',
  ];
  final RegExp pattern = classes.isEmpty
      ? RegExp(r'(?!)') // 什么都不勾：匹配不到任何字符。
      : RegExp('[${classes.join()}]', unicode: true);
  _typePatterns[key] = pattern;
  return pattern;
}
