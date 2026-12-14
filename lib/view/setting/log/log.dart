import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_notification/flutter_notification.dart'
    show NotificationHandle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/key.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/busy.dart';
import 'package:once_power/core/file.dart' show getFileInfo;
import 'package:once_power/core/log.dart';
import 'package:once_power/core/notification.dart';
import 'package:once_power/core/stats.dart';
import 'package:once_power/provider/scan.dart';
import 'package:once_power/service/storage.dart';
import 'package:once_power/widget/base/text.dart';
import 'package:once_power/widget/setting/card.dart';
import 'package:once_power/widget/setting/click_text.dart';
import 'package:once_power/widget/setting/menu.dart';

import 'table.dart';

/// 设置 → 日志：开关 + 已经写下来的日志文件。
///
/// 每行是一次操作（重命名 / 整理，看文件名里的 `r` / `o`）：时间、日志名称、
/// 这次处理了多少个文件，行尾能预览、恢复、删除。数据源就是软件目录 `logs`
/// 里那些文件，不另存索引 —— 用户在文件管理器里手删掉的日志，这里也跟着消失，
/// 不会出现「列表有、文件没有」的空行。
class LogView extends ConsumerStatefulWidget {
  const LogView({super.key});

  @override
  ConsumerState<LogView> createState() => _LogViewState();
}

class _LogViewState extends ConsumerState<LogView> {
  bool save = false;
  bool loading = true;
  List<RenameLog> logs = const <RenameLog>[];

  @override
  void initState() {
    super.initState();
    save = StorageService.getBoolDefault(AppKeys.saveLog);
    unawaited(_load());
  }

  Future<void> _load() async {
    final List<RenameLog> list = await loadRenameLogs();
    if (!mounted) return;
    setState(() {
      logs = list;
      loading = false;
    });
  }

  /// 删掉的是日志文件本身，磁盘上的文件一个都不动。
  Future<void> _delete(RenameLog log) async {
    final bool ok = await deleteRenameLog(log.path);
    if (!mounted) return;
    if (!ok) {
      showLogDeleteFailedNotification(log.name);
      return;
    }
    showLogDeleteDoneNotification(log.name);
    await _load();
  }

  /// 按日志把文件搬回原位置，再把搬回来的文件加进列表 —— 不然用户点完恢复，
  /// 界面上什么都看不到，还得自己去文件夹里确认。
  ///
  /// 恢复就是反向搬文件，跨盘搬一个几 GB 的片子要几十秒，所以卡片上有文件数
  /// 与字节进度、带「取消」；取消后已经搬回去的照算，剩下的留在整理后的位置。
  ///
  /// 从头到尾只有一张通知：恢复中借的是读取卡片的 id，读完就地改成「读取完成」，
  /// 跳过的文件作为附加一行写在卡片下面。以前是「恢复完成」+「读取中」两张叠着，
  /// 前一张刚出来就被顶掉，看着像闪了一下。
  Future<void> _restore(RenameLog log) async {
    // 正在读取文件时不接恢复：恢复完的文件要再走一遍读取才能进列表，而读取
    // 任务同一时间只有一个，硬塞进去会被直接忽略 —— 文件在磁盘上改回去了，
    // 列表里却什么都没有，卡片还会被上一轮的进度覆盖。
    if (ref.read(scanProvider).running) {
      showLogRestoreBusyNotification();
      return;
    }
    final List<RenameRecord> items = await readRenameLog(log.path);
    if (!mounted) return;
    if (items.isEmpty) {
      showLogDecodeErrorNotification();
      return;
    }

    // 重命名 / 整理 / 撤销正在搬文件时不接：这批记录里的路径可能正卡在临时名上。
    if (!beginFileTask()) {
      showFileBusyNotification();
      return;
    }

    bool cancelled = false;
    final NotificationHandle notice = showRestoreNotification(
      name: log.name,
      total: items.length,
      onCancel: () => cancelled = true,
    );
    // 跨盘复制每块都回调，节流到 100ms 再刷卡片。
    DateTime noticeAt = DateTime.fromMillisecondsSinceEpoch(0);
    void tick(int done, int total, int copied, int size) {
      final DateTime now = DateTime.now();
      if (now.difference(noticeAt) < const Duration(milliseconds: 100)) return;
      noticeAt = now;
      updateRestoreProgress(
        notice,
        done: done,
        total: total,
        copied: copied,
        size: size,
      );
    }

    final RestoreResult result;
    try {
      result = await restoreRecords(
        items,
        onProgress: tick,
        isCancelled: () => cancelled,
      );
    } finally {
      endFileTask();
    }
    if (!mounted) {
      // 界面已经关了，读取不会开始，这张卡片没人接手。
      notice.close();
      return;
    }
    if (result.cancelled) {
      // 已搬回去的那几个要重新读进列表，不然列表里还是整理后的旧路径，
      // 点它会报「已不存在」。取消是常事，不是异常，所以不当作失败处理。
      notice.close();
      showRestoreCancelledNotification(restored: result.restored.length);
      if (result.restored.isNotEmpty) {
        getFileInfo(ref, result.restored, added: result.restored.length);
      }
      return;
    }
    if (result.restored.isEmpty) {
      finishRestoreFailedNotification(notice);
      return;
    }
    final bool started = getFileInfo(
      ref,
      result.restored,
      added: result.restored.length,
      note: result.skipped == 0
          ? null
          : context.tr(
              AppL10n.logRestoreSkippedNum,
              namedArgs: <String, String>{'count': '${result.skipped}'},
            ),
    );
    // 恢复出来的文件全被黑名单滤掉（理论上不会发生），读取不会开始，
    // 这张「正在恢复」的卡片得自己收掉，不然转圈会一直挂着。
    if (!started) notice.close();
  }

  /// 打开日志目录：列表里只有「操作记录」，诊断日志（`diag-*.log`）和升级前
  /// 留在另一处目录的旧日志都得去文件管理器看，这里给个入口省得用户自己找。
  ///
  /// 用系统文件管理器打开而不是弹个 App 内的文件列表：用户多半是想把日志发给
  /// 别人，或者自己翻一翻、拖出去，原生窗口才有复制/拖拽这些能力。
  Future<void> _openDirectory() async {
    final bool ok = await openLogDirectory();
    if (!mounted || ok) return;
    showLogOpenFailedNotification();
  }

  @override
  Widget build(BuildContext context) {
    final Widget? stats = _stats(context);
    return SettingCard(
      title: context.tr(AppL10n.log),
      children: [
        ?stats,
        SettingMenu.toggle(
          label: context.tr(AppL10n.saveLog),
          value: save,
          onChanged: (bool value) {
            setState(() => save = value);
            unawaited(StorageService.setBool(AppKeys.saveLog, value));
          },
        ),
        // 路径不写在这一行上：绿色版在 exe 旁边、安装版在 LOCALAPPDATA，
        // 一条完整路径会把右侧按钮挤出去；打开后资源管理器的地址栏里有。
        SettingMenu(
          label: context.tr(AppL10n.logDirectory),
          action: EasyClickText(
            label: context.tr(AppL10n.logOpenDirectory),
            onPressed: () => unawaited(_openDirectory()),
          ),
        ),
        LogTable(
          logs: logs,
          loading: loading,
          onRestore: _restore,
          onDelete: _delete,
        ),
      ],
    );
  }

  /// 卡片最上面的累计统计：共处理 / 重命名 / 整理 / 修改日期。
  ///
  /// 哪个数字是 0 就不显示哪个，全 0 时整行都不出现 —— 刚装上的软件不该顶着
  /// 四个「0 个」。数字来自 [AppStats]，按路径去重的那份存在软件目录，这里只读
  /// 缓存，不碰磁盘。
  Widget? _stats(BuildContext context) {
    final List<(String, int)> rows = <(String, int)>[
      (AppL10n.logStatFiles, AppStats.files),
      (AppL10n.logStatRename, AppStats.count(StatAction.rename)),
      (AppL10n.logStatOrganize, AppStats.count(StatAction.organize)),
      (AppL10n.logStatDate, AppStats.count(StatAction.date)),
    ].where(((String, int) row) => row.$2 > 0).toList();
    if (rows.isEmpty) return null;
    final Color color = Theme.of(context).hintColor;
    return Wrap(
      spacing: AppNumber.space,
      runSpacing: AppNumber.spaceSmall,
      children: [
        for (final (String key, int value) in rows)
          BaseText(
            context.tr(key, namedArgs: <String, String>{'count': '$value'}),
            fontSize: 12,
            color: color,
          ),
      ],
    );
  }
}
