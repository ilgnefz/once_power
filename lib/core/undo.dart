import 'package:flutter_notification/flutter_notification.dart'
    show NotificationHandle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/core/busy.dart';
import 'package:once_power/core/log.dart';
import 'package:once_power/core/notification.dart';
import 'package:once_power/core/update/update.dart' show updateNameBy;
import 'package:once_power/model/rename.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/provider/scan.dart';
import 'package:once_power/provider/undo.dart';
import 'package:once_power/src/rust/api/model.dart';

/// 「取消」按钮置位。搬每一条之间、以及跨盘复制的每一块数据之后都会看它，
/// 置位后停止搬后续文件，已经搬回的不回滚。
bool _cancelled = false;

/// 撤销上一次操作：把勾选的文件按 [originPathsProvider] 记的旧路径搬回去。
///
/// 重命名和整理共用这一条：两者都是「文件从旧路径到了新路径」，撤销就是反过来
/// 搬一趟，和设置里按日志恢复是同一套动作（[restoreRecords]）。所以整理之后
/// 即使没开「保存日志」，底部也能一键撤回去。
///
/// 搬动有可能跨盘（整理把文件搬去了另一个盘），这一步对大文件很慢，所以
/// 通知卡上有文件数 + 字节进度，也能中途取消。
Future<void> undo(WidgetRef ref) async {
  // 读取还没走完时列表只有一半：这时撤销的只是先到的那几条，剩下的留在原地，
  // 看起来就像「撤了一半」。
  if (ref.read(scanProvider).running) {
    showLogRestoreBusyNotification();
    return;
  }

  final Map<String, String> recorded = ref.read(originPathsProvider);
  // 只撤销勾选的：撤销是「对选中的这批」动手，和重命名一致。没有记录、
  // 或者记录刚好等于当前路径（没动过）的不算。
  final List<FileInfo> files = <FileInfo>[
    for (final FileInfo file in ref.read(sortListProvider))
      if (file.checked &&
          recorded[file.id] != null &&
          recorded[file.id] != file.path)
        file,
  ];
  if (files.isEmpty) {
    showUndoNothingNotification();
    return;
  }

  final List<RenameRecord> records = <RenameRecord>[
    for (final FileInfo file in files)
      (from: recorded[file.id]!, to: file.path),
  ];
  // 恢复结果只回旧路径，按它找回 id 才能把列表里的条目改回去。
  final Map<String, String> idByOrigin = <String, String>{
    for (final FileInfo file in files) recorded[file.id]!: file.id,
  };

  // 别的批量操作（重命名 / 整理 / 恢复）正在搬文件时不接：重命名会把文件
  // 卡在临时名上，那会儿按旧路径搬不到东西。
  if (!beginFileTask()) {
    showFileBusyNotification();
    return;
  }
  _cancelled = false;
  final FileList notifier = ref.read(fileListProvider.notifier);
  final int total = records.length;
  final NotificationHandle handle = showUndoNotification(
    total: total,
    onCancel: () => _cancelled = true,
  );

  // 跨盘复制每块都会回调，逐块刷卡片会让测量布局白跑，节流到 100ms。
  DateTime noticeAt = DateTime.fromMillisecondsSinceEpoch(0);
  void tick(int done, int count, int copied, int size) {
    final DateTime now = DateTime.now();
    if (now.difference(noticeAt) < const Duration(milliseconds: 100)) return;
    noticeAt = now;
    updateUndoProgress(
      handle,
      done: done,
      total: count,
      copied: copied,
      size: size,
    );
  }

  final RestoreResult result;
  try {
    result = await restoreRecords(
      records,
      onProgress: tick,
      isCancelled: () => _cancelled,
    );
  } finally {
    endFileTask();
  }

  // 撤回去的条目：清掉撤销记录（不能再撤第二次），列表换回旧名字 / 旧文件夹。
  final Map<String, RenamedFile> done = <String, RenamedFile>{};
  final List<String> undone = <String>[];
  for (final String path in result.restored) {
    final String? id = idByOrigin[path];
    if (id == null) continue;
    undone.add(id);
    done[id] = splitPath(path);
  }
  ref.read(originPathsProvider.notifier).removeAll(undone);
  // 用 applyMoved 而不是 applyRenamed：撤销整理时所在文件夹也变了，只改 path
  // 会让列表的「文件夹」列停在旧值。
  notifier.applyMoved(done);
  // 名字 / 路径变了，面板里的匹配、分类序号这些要按新值重算一遍。
  updateNameBy(ref.container);

  finishUndoNotification(
    handle,
    total: total,
    restored: result.restored.length,
    skipped: result.skipped,
    cancelled: result.cancelled,
  );
}
