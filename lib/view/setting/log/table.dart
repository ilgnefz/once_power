import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import 'package:once_power/config/theme/theme.dart';
import 'package:once_power/constant/icon.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/dialog.dart';
import 'package:once_power/core/log.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:once_power/widget/base/text.dart';
import 'package:once_power/widget/base/tooltip.dart';

/// 日志列表：时间 / 名称 / 数量 / 操作四列。
///
/// 列表本身不管怎么删、怎么恢复，只把选中的那一行交给外面传进来的回调 ——
/// 那些动作要动内存、落盘、发通知，留在 [LogView] 里更合适。
class LogTable extends StatelessWidget {
  const LogTable({
    required this.logs,
    required this.loading,
    required this.onRestore,
    required this.onDelete,
    super.key,
  });

  final List<RenameLog> logs;
  final bool loading;
  final Future<void> Function(RenameLog log) onRestore;
  final Future<void> Function(RenameLog log) onDelete;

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

  /// 时间列的样板：固定 16 个字符，和 [_shortTime] 的输出等宽。
  static const String _timeSample = '2026-11-30 19:44';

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

  @override
  Widget build(BuildContext context) {
    final Map<int, TableColumnWidth> columns = _columns(context);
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
                    showLogPreview(context, logs, log, onRestore: onRestore),
              ),
              ClickIcon(
                icon: Icons.restore,
                size: 20,
                iconSize: 16,
                onPressed: () => unawaited(onRestore(log)),
              ),
              ClickIcon(
                svg: AppIcons.trash,
                size: 20,
                iconSize: 14,
                color: theme.colorScheme.error,
                onPressed: () => unawaited(onDelete(log)),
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
