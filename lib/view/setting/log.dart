import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_notification/flutter_notification.dart'
    show NotificationHandle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/config/theme/theme.dart';
import 'package:once_power/constant/icon.dart';
import 'package:once_power/constant/key.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/dialog.dart';
import 'package:once_power/core/file.dart' show getFileInfo;
import 'package:once_power/core/log.dart';
import 'package:once_power/core/notification.dart';
import 'package:once_power/core/stats.dart';
import 'package:once_power/provider/scan.dart';
import 'package:once_power/service/storage.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:once_power/widget/base/text.dart';
import 'package:once_power/widget/base/tooltip.dart';
import 'package:once_power/widget/setting/card.dart';
import 'package:once_power/widget/setting/click_text.dart';
import 'package:once_power/widget/setting/menu.dart';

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
  /// 表格文字统一 13 号；量列宽时用的也必须是这一份，不然会量偏。
  static TextStyle? _textStyle(BuildContext context) =>
      Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 13);

  /// 量一段文字的宽度。
  static double _measure(BuildContext context, String text) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: text, style: _textStyle(context)),
      textDirection: Directionality.of(context),
      maxLines: 1,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final double width = painter.width;
    painter.dispose();
    return width;
  }

  /// 首列左边距大一点贴住卡片内边，中间列左右各 8 就够。
  static const EdgeInsets _padHead = EdgeInsets.only(
    left: AppNumber.padding,
    right: AppNumber.paddingMedium,
  );
  static const EdgeInsets _padMiddle = EdgeInsets.symmetric(
    horizontal: AppNumber.paddingMedium,
  );

  /// 操作格：三颗 20 的图标按等距铺开，两边内边距收窄，80 宽的列刚好装下。
  static const EdgeInsets _padAction = EdgeInsets.only(
    left: AppNumber.paddingSmall,
    right: AppNumber.paddingMedium,
  );

  /// 列宽：时间 / 名称 / 数量 / 操作。
  ///
  /// 时间按实际字体量出来，不写死 —— 之前给时间写死过 132、156，换个字体或者
  /// 调大系统缩放就变成 `2026-11-30 19:4…`。量完只加单元格内边距，不留余量。
  ///
  /// 没有「类型」列：重命名和整理靠文件名里的 `log_r` / `log_o` 区分，名称
  /// 那一格已经显示全名了，单独占一列还得多备三份翻译。
  Map<int, TableColumnWidth> _columns(BuildContext context) {
    final double time = _measure(context, _timeSample).ceilToDouble();
    return <int, TableColumnWidth>{
      0: FixedColumnWidth(time + _padHead.horizontal),
      1: const FlexColumnWidth(),
      2: const FixedColumnWidth(52),
      3: const FixedColumnWidth(80),
    };
  }

  /// 时间列的样板：固定 16 个字符，和 `_shortTime` 的输出等宽。
  static const String _timeSample = '2026-11-30 19:44';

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
      showErrorNotification(context.tr(AppL10n.logDeleteFailed), log.name);
      return;
    }
    showSuccessNotification(context.tr(AppL10n.logDeleteDone), log.name);
    await _load();
  }

  /// 按日志把文件名改回去，再把改回来的文件加进列表 —— 不然用户点完恢复，
  /// 界面上什么都看不到，还得自己去文件夹里确认。
  ///
  /// 从头到尾只有一张通知：恢复中借的是读取卡片的 id，读完就地改成「读取完成」，
  /// 跳过的文件作为附加一行写在卡片下面。以前是「恢复完成」+「读取中」两张叠着，
  /// 前一张刚出来就被顶掉，看着像闪了一下。
  Future<void> _restore(RenameLog log) async {
    // 正在读取文件时不接恢复：恢复完的文件要再走一遍读取才能进列表，而读取
    // 任务同一时间只有一个，硬塞进去会被直接忽略 —— 文件在磁盘上改回去了，
    // 列表里却什么都没有，卡片还会被上一轮的进度覆盖。
    if (ref.read(scanProvider).running) {
      showInfoNotification(context.tr(AppL10n.logRestoreBusy), '');
      return;
    }
    final NotificationHandle notice = showRestoreNotification(log.name);
    final RestoreResult result = await restoreRenameLog(log.path);
    if (!mounted) {
      // 界面已经关了，读取不会开始，这张「正在恢复」的卡片没人接手。
      notice.close();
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
    showErrorNotification(context.tr(AppL10n.logOpenFailed), '');
  }

  @override
  Widget build(BuildContext context) {
    final Map<int, TableColumnWidth> columns = _columns(context);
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
        _table(context, columns),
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

  Widget _table(BuildContext context, Map<int, TableColumnWidth> columns) {
    final Color line = context.tableLine;
    // 有日志时高度跟着条数走（上限 300，多了内部滚）；空态 / 加载中固定
    // 200 —— 比原来的一整块 300 矮三分之一，不必用大片空白框两行字。
    final bool hasLogs = !loading && logs.isNotEmpty;
    return Container(
      width: double.infinity,
      height: hasLogs ? null : 200.0,
      constraints: hasLogs ? const BoxConstraints(maxHeight: 300) : null,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppNumber.radius),
        border: Border.all(color: line),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _header(context, line, columns),
          if (hasLogs)
            // 表格用 [Table]，横线竖线交给 [TableBorder] 画 —— 自己拼 Row +
            // Divider 时列宽要手算，线也容易画歪；Table 的列宽一套配置
            // 表头和数据行各自复用同一份，天然对齐。
            Flexible(
              child: SingleChildScrollView(
                child: Table(
                  columnWidths: columns,
                  defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                  border: TableBorder(
                    horizontalInside: BorderSide(color: line),
                    verticalInside: BorderSide(color: line),
                  ),
                  children: [
                    for (final RenameLog log in logs) _row(context, log),
                  ],
                ),
              ),
            )
          else
            Expanded(
              child: loading ? const SizedBox.shrink() : _empty(context),
            ),
        ],
      ),
    );
  }

  /// 表头单独一张单行 [Table]：列宽和下面那张一模一样，滚列表时表头不跟着
  /// 走，分隔线只要底部一条。
  Widget _header(
    BuildContext context,
    Color line,
    Map<int, TableColumnWidth> columns,
  ) {
    final Color color = Theme.of(context).hintColor;
    return Table(
      columnWidths: columns,
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      border: TableBorder(
        bottom: BorderSide(color: line),
        verticalInside: BorderSide(color: line),
      ),
      children: [
        TableRow(
          children: [
            _cell(
              BaseText(context.tr(AppL10n.logTime), fontSize: 13, color: color),
              padding: _padHead,
            ),
            _cell(
              BaseText(context.tr(AppL10n.logName), fontSize: 13, color: color),
            ),
            _cell(
              BaseText(
                context.tr(AppL10n.logCount),
                fontSize: 13,
                color: color,
                textAlign: TextAlign.center,
              ),
              alignment: Alignment.center,
            ),
            _cell(
              BaseText(
                context.tr(AppL10n.logAction),
                fontSize: 13,
                color: color,
                textAlign: TextAlign.center,
              ),
              alignment: Alignment.center,
              padding: _padAction,
            ),
          ],
        ),
      ],
    );
  }

  TableRow _row(BuildContext context, RenameLog log) {
    final ThemeData theme = Theme.of(context);
    return TableRow(
      children: [
        _cell(BaseText(_shortTime(log.time), fontSize: 13), padding: _padHead),
        _cell(
          EasyTooltip(
            tip: log.name,
            child: BaseText(log.name, fontSize: 13, color: theme.hintColor),
          ),
        ),
        _cell(
          BaseText('${log.count}', fontSize: 13, textAlign: TextAlign.center),
          alignment: Alignment.center,
        ),
        _cell(
          Row(
            mainAxisAlignment: .spaceAround,
            children: [
              ClickIcon(
                icon: Icons.visibility_outlined,
                size: 20,
                iconSize: 16,
                onPressed: () =>
                    showLogPreview(context, logs, log, onRestore: _restore),
              ),
              ClickIcon(
                icon: Icons.restore,
                size: 20,
                iconSize: 16,
                onPressed: () => unawaited(_restore(log)),
              ),
              ClickIcon(
                svg: AppIcons.trash,
                size: 20,
                iconSize: 14,
                color: theme.colorScheme.error,
                onPressed: () => unawaited(_delete(log)),
              ),
            ],
          ),
          padding: _padAction,
        ),
      ],
    );
  }

  /// 一格：[Table] 的单元格不带内边距，行高也得自己撑，统一在这里做。
  Widget _cell(
    Widget child, {
    Alignment alignment = Alignment.centerLeft,
    EdgeInsets padding = _padMiddle,
  }) {
    return SizedBox(
      height: AppNumber.widgetHeight,
      child: Padding(
        padding: padding,
        child: Align(alignment: alignment, child: child),
      ),
    );
  }

  Widget _empty(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppNumber.padding * 2),
        child: BaseText(
          context.tr(AppL10n.logEmpty),
          maxLines: null,
          textAlign: TextAlign.center,
          color: Theme.of(context).hintColor,
        ),
      ),
    );
  }
}

/// 时间显示到分钟：秒在日志文件名里，列宽留着给名称。
String _shortTime(DateTime time) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${time.year}-${two(time.month)}-${two(time.day)} '
      '${two(time.hour)}:${two(time.minute)}';
}
