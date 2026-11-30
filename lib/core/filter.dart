import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/core/group.dart' show compareValue, infoValue;
import 'package:once_power/core/select.dart' show removeFiles;
import 'package:once_power/core/update/update.dart' show requestUpdateName;
import 'package:once_power/enmu/rule.dart';
import 'package:once_power/model/rule.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/src/rust/api/model.dart';

/// 筛选菜单里的动作全部直接改列表，不另存一份「筛选条件」。
///
/// 和排序不同：排序只是换一种看的方式，筛选是**真的**把文件移出去 / 改勾选，
/// 移出去的那些以后还能重新拖进来。旧版也是这么做的，用户的心智模型是「清理
/// 列表」，不是「打开一个过滤器」。

/// 只留勾选的：没勾的整批移出列表。
void removeUnchecked(WidgetRef ref) => removeFiles(ref, <String>[
  for (final FileInfo file in ref.read(fileListProvider))
    if (!file.checked) file.id,
]);

/// 把勾选的移出列表，没勾的留着。
void removeChecked(WidgetRef ref) => removeFiles(ref, <String>[
  for (final FileInfo file in ref.read(fileListProvider))
    if (file.checked) file.id,
]);

/// 反选：勾的变没勾、没勾的变勾上。
void invertChecked(WidgetRef ref) {
  final List<String> toCheck = <String>[];
  final List<String> toUncheck = <String>[];
  for (final FileInfo file in ref.read(fileListProvider)) {
    (file.checked ? toUncheck : toCheck).add(file.id);
  }
  if (toCheck.isEmpty && toUncheck.isEmpty) return;
  final FileList notifier = ref.read(fileListProvider.notifier);
  // 两批 id 互不相交，各发一次通知比逐条改便宜得多。
  notifier.setChecked(toUncheck, false);
  notifier.setChecked(toCheck, true);
  requestUpdateName(ref);
}

/// 这批文件是不是**全部**勾着。
///
/// 空集返回 false：一个文件都没有的时候按钮该显示「没勾」，不该显示成
/// 「已经全选了」。
bool allChecked(Iterable<FileInfo> files) {
  bool any = false;
  for (final FileInfo file in files) {
    any = true;
    if (!file.checked) return false;
  }
  return any;
}

/// 按条件切换勾选：整批都勾着就取消，否则全勾上。
///
/// 筛选菜单里一行代表一整批（一个类型 / 一个扩展名 / 一个文件夹），点它
/// 要么整批选上、要么整批取消 —— 这样「只想留 png」就是点两下的事。
void _toggleWhere(WidgetRef ref, bool Function(FileInfo file) test) {
  final List<FileInfo> targets = <FileInfo>[
    for (final FileInfo file in ref.read(fileListProvider))
      if (test(file)) file,
  ];
  if (targets.isEmpty) return;
  ref
      .read(fileListProvider.notifier)
      .setChecked(
        targets.map((FileInfo file) => file.id),
        !allChecked(targets),
      );
  requestUpdateName(ref);
}

void toggleType(WidgetRef ref, FileType type) =>
    _toggleWhere(ref, (FileInfo file) => file.fileType == type);

void toggleExtension(WidgetRef ref, String ext) =>
    _toggleWhere(ref, (FileInfo file) => file.ext == ext);

void toggleFolder(WidgetRef ref, String folder) =>
    _toggleWhere(ref, (FileInfo file) => file.folder == folder);

/// 全选 / 全不选，按「当前不是全选就全选」算。
void toggleAll(WidgetRef ref) {
  final bool check = !allChecked(ref.read(fileListProvider));
  ref.read(fileListProvider.notifier).toggleAllChecked(check);
  requestUpdateName(ref);
}

/// 套用条件过滤。
///
/// 多条规则的顺序有意义：后面的规则覆盖前面同一项的判断，所以先把每条规则
/// 的结果按文件汇总，最后一次性作用到列表上 —— 逐条边算边改的话，被上一条
/// 移走的文件下一条就看不见了。
void applyFilterRules(WidgetRef ref, List<FilterRule> rules) {
  if (rules.isEmpty) return;
  final List<FileInfo> files = ref.read(fileListProvider);
  final Set<String> dropped = <String>{};
  final Map<String, bool> wanted = <String, bool>{};
  for (final FilterRule rule in rules) {
    // 空值配上「包含」等于匹配全部：用户把输入框清空一下，整张列表就被
    // 移走了。想全选 / 全不选有专门的按钮，这里跳过。清空输入框后
    // 「包含空」这条规则反正什么也没说。
    if (rule.value.isEmpty) continue;
    for (final FileInfo file in files) {
      if (!compareValue(
        rule.operator,
        rule.value,
        infoValue(rule.info, file),
      )) {
        continue;
      }
      switch (rule.action) {
        case FilterAction.remove:
          dropped.add(file.id);
        case FilterAction.check:
          wanted[file.id] = true;
        case FilterAction.uncheck:
          wanted[file.id] = false;
      }
    }
  }

  final FileList notifier = ref.read(fileListProvider.notifier);
  notifier.setChecked(<String>[
    for (final MapEntry<String, bool> entry in wanted.entries)
      if (!dropped.contains(entry.key) && entry.value) entry.key,
  ], true);
  notifier.setChecked(<String>[
    for (final MapEntry<String, bool> entry in wanted.entries)
      if (!dropped.contains(entry.key) && !entry.value) entry.key,
  ], false);
  // 移除放最后：它会清选中、清撤销记录、再重算一次名字。
  removeFiles(ref, dropped.toList());
  // 一条都没移走时 removeFiles 直接返回，勾选变了名字还得重算。
  if (dropped.isEmpty) requestUpdateName(ref);
}
