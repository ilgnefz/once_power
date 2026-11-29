import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/core/notification.dart';
import 'package:once_power/core/sort.dart';
import 'package:once_power/core/update/update.dart';
import 'package:once_power/provider/controller.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/provider/list.dart';
import 'package:once_power/src/rust/api/model.dart';

/// 把选中的文件暂存起来：从列表移除，放进暂存区（顶部角标显示数量）。
///
/// 暂存是「先放一边」，不是删除 —— 文件对象连同 `checked`、分组、新名字都
/// 原样保留，取出时照旧。
///
/// 全部暂存会得到一张空列表：没有可右键的锚点，「至前面 / 至后面」也就无从
/// 谈起。所以直接拒绝并提示，与旧版一致。
void stashFiles(WidgetRef ref, List<String> ids) {
  final List<FileInfo> all = ref.read(fileListProvider);
  final Set<String> targets = ids.toSet();
  final List<FileInfo> stashed = <FileInfo>[
    for (final FileInfo file in all)
      if (targets.contains(file.id)) file,
  ];
  if (stashed.isEmpty) return;
  if (stashed.length == all.length) {
    showErrorNotification(tr(AppL10n.stashError), tr(AppL10n.stashErrorInfo));
    return;
  }
  ref.read(fileListProvider.notifier).removeIds(targets);
  ref.read(stashListProvider.notifier).addAll(stashed);
  // 被暂存的 id 已经从列表消失，留在 controller 里只会让角标和后续批量动作
  // 对不上。
  ref.read(selectionControllerProvider).clear();
  requestUpdateName(ref);
}

/// 把暂存的文件插回列表：插到右键这一条的前面 / 后面。
///
/// 一次取出整个暂存区（暂存区就是一个临时剪贴板）。取出后选中它们，方便
/// 接着移动或再操作一次。
void restoreStash(WidgetRef ref, FileInfo anchor, {required bool behind}) {
  final List<FileInfo> stashed = ref.read(stashListProvider);
  if (stashed.isEmpty) return;
  // 排序状态下「插到它前面」指的是眼里看到的位置，而 base 列表还是添加顺序。
  // 先把手头的显示顺序固化成真实顺序、切回默认排序，锚点下标才对得上。
  freezeOrder(ref);
  ref
      .read(fileListProvider.notifier)
      .insertNear(anchor.id, stashed, behind: behind);
  ref.read(stashListProvider.notifier).clear();
  ref.read(selectionControllerProvider).setIds(<String>[
    for (final FileInfo file in stashed) file.id,
  ]);
  // 插进来的条目会撑开分类 / 前后缀序号，顺序和数量都变了，必须重算。
  requestUpdateName(ref);
}
