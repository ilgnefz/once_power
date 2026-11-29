import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/constant/key.dart';
import 'package:once_power/core/update/normal.dart' show dateOf;
import 'package:once_power/core/update/update.dart';
import 'package:once_power/enmu/date.dart';
import 'package:once_power/enmu/file.dart' as ui;
import 'package:once_power/enmu/rule.dart';
import 'package:once_power/model/advance.dart' show advanceAllGroup;
import 'package:once_power/model/rule.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/service/storage.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:path/path.dart' as p;

/// 右键菜单里「设到这个组」的取值前缀。
///
/// 组名是用户起的，什么字符都可能有，不能直接当 `onSelected` 的键用；加个
/// 前缀既能和固定项区分，也能原样还原组名。
const String groupMenuPrefix = 'group:';

/// 右键菜单里「自动分组」四个子项的取值前缀，后面接 [AutoGroupType.name]。
const String autoGroupPrefix = 'auto:';

/// 右键菜单里「删除这个组」的取值前缀，后面接组名。
///
/// 不能复用 [groupMenuPrefix]：同一级菜单里「设到组里」和「删掉组」是两个
/// 完全不同的后果，靠前缀就必须能分开认。
const String groupDeletePrefix = 'deleteGroup:';

/// 存档里的组名列表：用户用过的组，右键菜单和编辑组弹窗都从这里读。
List<String> loadGroups() => StorageService.getStringList(AppKeys.groupList);

Future<void> _saveGroups(List<String> groups) =>
    StorageService.setStringList(AppKeys.groupList, groups);

/// 「全部」是保留字：文件上的组名用它表示「不分组」，菜单里它表示「不限组」，
/// 真让用户拿它当组名，这两层含义就混了。
bool isReservedGroup(String name) => name == advanceAllGroup || name == '全部';

/// 把新组名并进存档。已经有就什么都不做。
Future<void> saveGroupName(String name) async {
  if (name.isEmpty || isReservedGroup(name)) return;
  final List<String> groups = loadGroups();
  if (groups.contains(name)) return;
  await _saveGroups(<String>[...groups, name]);
}

/// 把 [ids] 设到 [group]。
///
/// [toggle] 为 true 时「整批都已经在这个组里」就改成取消分组 —— 菜单里再点
/// 一次同一个组等于退出这个组，比每次都去翻「清空分组」顺手。编辑组弹窗里是
/// 明确的「设成这个组」，传 false：用户刚新建的组不该被当成重复点击清掉。
void setFilesGroup(
  WidgetRef ref,
  List<String> ids,
  String group, {
  bool toggle = true,
}) {
  final String next = toggle && allInGroup(ref, ids, group) ? '' : group;
  ref.read(fileListProvider.notifier).setGroup(ids, next);
  if (next.isNotEmpty) unawaited(saveGroupName(next));
  requestUpdateName(ref);
}

/// 这批条目是不是都已经在 [group] 里。
///
/// 混着的时候按「没全在」算：点一个组名还是把整批设过去，而不是把其中
/// 本来在别的组里的那几个也一并清空。菜单里组名的子项文案也照这个判断 ——
/// 说的和做的必须是同一件事。
bool allInGroup(WidgetRef ref, List<String> ids, String group) {
  final Set<String> targets = ids.toSet();
  bool found = false;
  for (final FileInfo file in ref.read(fileListProvider)) {
    if (!targets.contains(file.id)) continue;
    if (file.group != group) return false;
    found = true;
  }
  return found;
}

/// 删除一个组：先把用它的文件清成「不分组」，再从存档里去掉。
///
/// 只删存档不清文件的话，那些文件会停在一个菜单里已经找不到的组名下，
/// 既改不回来也看不出属于哪个组。
Future<void> deleteGroup(WidgetRef ref, String name) async {
  final List<String> ids = <String>[
    for (final FileInfo file in ref.read(fileListProvider))
      if (file.group == name) file.id,
  ];
  ref.read(fileListProvider.notifier).setGroup(ids, '');
  // 先同步把 UI 相关的事做完，再写存档：await 之后弹窗可能已经关了，
  // 那时再碰 ref.context 会拿到已经失效的 context。
  requestUpdateName(ref);
  final List<String> groups = loadGroups()..removeWhere((e) => e == name);
  await _saveGroups(groups);
}

/// 条件分组：按顺序给「已勾选」的文件套规则，后命中的规则覆盖前面的。
///
/// 只处理勾选项 —— 分组影响重命名（序号按组计数、菜单按组生效），对没勾选
/// 的文件动组只会让用户莫名其妙。
void ruleGroupFiles(WidgetRef ref, List<GroupRule> rules) {
  if (rules.isEmpty) return;
  final List<FileInfo> checked = <FileInfo>[
    for (final FileInfo file in ref.read(sortListProvider))
      if (file.checked) file,
  ];
  if (checked.isEmpty) return;
  final Map<String, String> byId = <String, String>{};
  final List<String> names = <String>[];
  for (final GroupRule rule in rules) {
    // 没填组名的规则不算数：多半是刚加了一行还没填完。这里要是照旧写成空组，
    // 等于把匹配到的文件悄悄清出原来的组，比什么都不做更糟。
    final String group = rule.group.trim();
    if (group.isEmpty) continue;
    for (final FileInfo file in checked) {
      if (!compareValue(
        rule.operator,
        rule.value,
        infoValue(rule.info, file),
      )) {
        continue;
      }
      byId[file.id] = group;
      if (!names.contains(group)) names.add(group);
    }
  }
  if (byId.isEmpty) return;
  ref.read(fileListProvider.notifier).setGroups(byId);
  for (final String name in names) {
    unawaited(saveGroupName(name));
  }
  requestUpdateName(ref);
}

/// 自动分组：直接拿某个字段的取值当组名。
///
/// [date] 只在 [AutoGroupType.date] 时用，由弹窗返回；别的类型按字段取值分，
/// 取不到值（没有日期、没有后缀）的文件保持原样。
void autoGroupFiles(WidgetRef ref, AutoGroupType type, {DateGroupInfo? date}) {
  final Map<String, String> byId = <String, String>{};
  for (final FileInfo file in ref.read(sortListProvider)) {
    if (!file.checked) continue;
    final String group = switch (type) {
      AutoGroupType.folder => p.basename(file.folder),
      AutoGroupType.extension => file.ext,
      AutoGroupType.type => typeName(file.fileType),
      AutoGroupType.date => dateGroupName(date ?? DateGroupInfo(), file),
    };
    if (group.isEmpty) continue;
    byId[file.id] = group;
  }
  if (byId.isEmpty) return;
  ref.read(fileListProvider.notifier).setGroups(byId);
  for (final String group in byId.values.toSet()) {
    unawaited(saveGroupName(group));
  }
  requestUpdateName(ref);
}

/// 日期分组的组名：勾了哪几段就拼哪几段，比如 `2024-05`、`2024-05-01`。
/// 星期那一段是 ISO 的 1-7，配着日期看才知道是哪一天。
String dateGroupName(DateGroupInfo info, FileInfo file) {
  final DateTime? date = dateOf(info.type, file);
  if (date == null) return '';
  String two(int value) => value.toString().padLeft(2, '0');
  return <String>[
    if (info.year) date.year.toString(),
    if (info.month) two(date.month),
    if (info.day) two(date.day),
    if (info.week) '${date.weekday}',
  ].join('-');
}

/// 条件里「拿什么去比」：统一成字符串，日期按 `yyyy-MM-dd` 给，方便用户改写。
String infoValue(InfoType type, FileInfo file) {
  switch (type) {
    case InfoType.name:
      return file.name;
    case InfoType.newName:
      return file.newName;
    case InfoType.folder:
      return file.folder;
    case InfoType.extension:
      return file.ext;
    case InfoType.created:
    case InfoType.modified:
    case InfoType.accessed:
    case InfoType.captured:
      final DateTime? date = dateOf(_dateTypeOf(type), file);
      if (date == null) return '';
      String two(int value) => value.toString().padLeft(2, '0');
      return '${date.year}-${two(date.month)}-${two(date.day)}';
  }
}

DateType _dateTypeOf(InfoType type) => switch (type) {
  InfoType.created => DateType.created,
  InfoType.modified => DateType.modified,
  InfoType.accessed => DateType.accessed,
  _ => DateType.exif,
};

/// 文本比包含 / 相等，日期比先后。
///
/// 只写四位的年份当整年边界：`早于 2024` 到 2023 年底为止、`早于等于 2024`
/// 把整年都算进来，`晚于 2024` 从 2025 起、`晚于等于 2024` 也含整年。不这么
/// 分的话，「早于等于 2024」会变成「早于等于 2024-01-01」，把 2024 年的文件
/// 几乎全排除掉。
bool compareValue(CompareOperator operator, String expected, String actual) {
  switch (operator) {
    case CompareOperator.contain:
      return actual.contains(expected);
    case CompareOperator.notContain:
      return !actual.contains(expected);
    case CompareOperator.equal:
      return actual == expected;
    case CompareOperator.notEqual:
      return actual != expected;
    case CompareOperator.before:
    case CompareOperator.after:
    case CompareOperator.beforeOrEqual:
    case CompareOperator.afterOrEqual:
      final DateTime? left = DateTime.tryParse(actual);
      final DateTime? right = DateTime.tryParse(_boundary(expected, operator));
      if (left == null || right == null) return false;
      final int diff = left.compareTo(right);
      return switch (operator) {
        CompareOperator.before => diff < 0,
        CompareOperator.after => diff > 0,
        CompareOperator.beforeOrEqual => diff <= 0,
        _ => diff >= 0,
      };
  }
}

String _boundary(String value, CompareOperator operator) {
  final bool isYear = value.length == 4 && int.tryParse(value) != null;
  if (!isYear) return value;
  // 开了区间的那一头取整年的端点：`早于` / `晚于等于` 取年初，`早于等于` /
  // `晚于` 取年末。
  final bool startOfYear =
      operator == CompareOperator.before ||
      operator == CompareOperator.afterOrEqual;
  return '$value-${startOfYear ? '01-01' : '12-31'}';
}

/// UI 的分类枚举和 Rust 侧不是同一个类型（`doc` / `document`），只能按名字翻译。
String typeName(FileType type) => switch (type) {
  FileType.image => ui.FileType.image.label,
  FileType.video => ui.FileType.video.label,
  FileType.audio => ui.FileType.audio.label,
  FileType.document => ui.FileType.doc.label,
  FileType.archive => ui.FileType.archive.label,
  FileType.folder => ui.FileType.folder.label,
  FileType.other => ui.FileType.other.label,
};
