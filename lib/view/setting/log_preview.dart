import 'dart:async';
import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_dropdown/flutter_dropdown.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/config/theme/theme.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/format.dart';
import 'package:once_power/core/log.dart';
import 'package:once_power/widget/base/dialog.dart';
import 'package:once_power/widget/base/dropdown.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:once_power/widget/base/text.dart';

/// 预览一份日志：时间、旧路径、新路径。
///
/// 标题就是日志名称 —— 它本身就是那个下拉框的触发器，点开可以跳到别的日志，
/// 不用关掉再点一次。底部的「恢复」和列表里的恢复是同一套逻辑，从外面传进来。
void showLogPreview(
  BuildContext context,
  List<RenameLog> logs,
  RenameLog selected, {
  required void Function(RenameLog log) onRestore,
}) {
  showDialog<void>(
    context: context,
    builder: (BuildContext _) =>
        _LogPreviewDialog(logs: logs, initial: selected, onRestore: onRestore),
  );
}

class _LogPreviewDialog extends StatefulWidget {
  const _LogPreviewDialog({
    required this.logs,
    required this.initial,
    required this.onRestore,
  });

  final List<RenameLog> logs;
  final RenameLog initial;
  final void Function(RenameLog log) onRestore;

  @override
  State<_LogPreviewDialog> createState() => _LogPreviewDialogState();
}

class _LogPreviewDialogState extends State<_LogPreviewDialog> {
  /// 时间定宽，两条路径各吃一半剩余宽度。
  static const Map<int, TableColumnWidth> _columns =
      <int, TableColumnWidth>{
        0: FixedColumnWidth(160),
        1: FlexColumnWidth(),
        2: FlexColumnWidth(),
      };

  static const EdgeInsets _padHead = EdgeInsets.only(
    left: AppNumber.padding,
    right: AppNumber.paddingMedium,
  );
  static const EdgeInsets _padMiddle = EdgeInsets.symmetric(
    horizontal: AppNumber.paddingMedium,
  );
  static const EdgeInsets _padTail = EdgeInsets.only(
    left: AppNumber.paddingMedium,
    right: AppNumber.padding,
  );

  late RenameLog log;
  List<RenameRecord> records = const <RenameRecord>[];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    log = widget.initial;
    unawaited(_load());
  }

  Future<void> _load() async {
    final List<RenameRecord> items = await readRenameLog(log.path);
    if (!mounted) return;
    setState(() {
      records = items;
      loading = false;
    });
  }

  void _select(RenameLog value) {
    if (value.path == log.path) return;
    setState(() {
      log = value;
      records = const <RenameRecord>[];
      loading = true;
    });
    unawaited(_load());
  }

  @override
  Widget build(BuildContext context) {
    final Color line = context.tableLine;
    // 预览要看完整路径，比设置页的弹窗宽一截；窗口被拖窄时跟着收，别溢出。
    final double width = math.min(
      860.0,
      MediaQuery.sizeOf(context).width - 80.0,
    );
    return BaseDialog(
      width: width,
      child: Padding(
        padding: const EdgeInsets.all(AppNumber.padding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: AppNumber.widgetHeight,
              child: Center(child: _selector(context)),
            ),
            const SizedBox(height: AppNumber.spaceMedium),
            // 高度跟着内容走：记录少时不留空白，多了到 460 封顶再滚。
            Container(
              constraints: const BoxConstraints(maxHeight: 460),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppNumber.radius),
                border: Border.all(color: line),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _header(context, line),
                  Flexible(
                    child: loading
                        ? const SizedBox.shrink()
                        : SingleChildScrollView(
                            child: Table(
                              columnWidths: _columns,
                              defaultVerticalAlignment:
                                  TableCellVerticalAlignment.middle,
                              border: TableBorder(
                                horizontalInside: BorderSide(color: line),
                                verticalInside: BorderSide(color: line),
                              ),
                              children: [
                                for (final RenameRecord record in records)
                                  _row(context, record),
                              ],
                            ),
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppNumber.space),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              spacing: AppNumber.spaceSmall,
              children: [
                TextButton(
                  onPressed: loading ? null : () => widget.onRestore(log),
                  child: Text(context.tr(AppL10n.logRestore)),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(context.tr(AppL10n.logClose)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 标题就是这个下拉框：显示当前日志名，点开能换一份日志。
  ///
  /// 之前左边还平铺了一遍 `log.name`，右边下拉框里又是同一个名字，重复了。
  /// 触发器只包一层 [Padding]：`HoverBox` / `Container(alignment: …)` 这类
  /// 带对齐的容器在有界宽度里会撑满整行，标题宽度就不只是文字宽度了。
  Widget _selector(BuildContext context) {
    return EasyAnchoredDropdown<String>(
      value: log.path,
      width: 200,
      textStyle: Theme.of(context).textTheme.bodyMedium,
      items: [
        for (final RenameLog item in widget.logs)
          AnchoredDropdownItem<String>(
            item.path,
            child: BaseText(item.name, fontSize: 13),
          ),
      ],
      onChanged: (String path) {
        final int index = widget.logs.indexWhere(
          (RenameLog e) => e.path == path,
        );
        if (index < 0) return;
        _select(widget.logs[index]);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2.0),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 2.0,
          children: [
            BaseText(log.name, fontSize: 15),
            const BaseIcon(icon: Icons.keyboard_arrow_down_rounded, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context, Color line) {
    final Color color = Theme.of(context).hintColor;
    return Table(
      columnWidths: _columns,
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      border: TableBorder(
        bottom: BorderSide(color: line),
        verticalInside: BorderSide(color: line),
      ),
      children: [
        TableRow(
          children: [
            _cell(
              BaseText(
                context.tr(AppL10n.logTime),
                fontSize: 13,
                color: color,
              ),
              padding: _padHead,
            ),
            _cell(
              BaseText(
                context.tr(AppL10n.logOldPath),
                fontSize: 13,
                color: color,
              ),
            ),
            _cell(
              BaseText(
                context.tr(AppL10n.logNewPath),
                fontSize: 13,
                color: color,
              ),
              padding: _padTail,
            ),
          ],
        ),
      ],
    );
  }

  TableRow _row(BuildContext context, RenameRecord record) {
    return TableRow(
      children: [
        _cell(
          BaseText(
            formatDateTime(log.time.millisecondsSinceEpoch),
            fontSize: 13,
          ),
          padding: _padHead,
        ),
        _cell(_path(record.from)),
        _cell(_path(record.to), padding: _padTail),
      ],
    );
  }

  /// 路径完整显示，不省略：这里是给用户核对「到底改成了什么」的地方，
  /// 弹窗已经加宽，再长的路径折行就是了 —— 省略掉刚好是文件名那一截。
  Widget _path(String path) {
    return BaseText(
      path,
      fontSize: 13,
      color: Theme.of(context).hintColor,
      maxLines: null,
    );
  }

  /// 一格：[Table] 的单元格不带内边距、行高也得自己撑。
  ///
  /// 用 `minHeight` 而不是定高 —— 路径换行时这一行要能长高。
  Widget _cell(
    Widget child, {
    Alignment alignment = Alignment.centerLeft,
    EdgeInsets padding = _padMiddle,
  }) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppNumber.widgetHeight),
      child: Padding(
        padding: padding,
        child: Align(alignment: alignment, child: child),
      ),
    );
  }
}