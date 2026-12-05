import 'dart:async';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_notification/flutter_notification.dart'
    show NotificationHandle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart'
    show PlatformInt64;
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/core/notification.dart';
import 'package:once_power/core/stats.dart';
import 'package:once_power/enmu/date.dart';
import 'package:once_power/model/date.dart';
import 'package:once_power/model/file.dart';
import 'package:once_power/model/notification.dart';
import 'package:once_power/provider/date.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/provider/scan.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/src/rust/api/simple.dart';

/// 正在跑就忽略再次点击：三个时间一起写，连点会把同一批文件写两遍。
bool _running = false;

/// 把勾选文件的创建 / 修改 / 访问时间写成表单里的时间。
///
/// 语义和旧版一致：空输入框不动；`0000-01-01` / `00:00:00.000` 是占位符，
/// 表示沿用文件原有的日期 / 时间；「自身时间增减」按文件各自的时间算间隔。
Future<void> updateDate(WidgetRef ref) async {
  if (_running) return;
  if (ref.read(scanProvider).running) {
    showInfoNotification(tr(AppL10n.notifyReading), tr(AppL10n.notifyDateBusy));
    return;
  }
  final List<FileInfo> files = <FileInfo>[
    for (final FileInfo file in ref.read(sortListProvider))
      if (file.checked) file,
  ];
  if (files.isEmpty) return;

  final DateProperty property = ref.read(fileDatePropertyProvider);
  final int total = files.length;
  final NotificationHandle handle = showDateModifyNotification(total: total);
  final List<RenameFailure> failures = <RenameFailure>[];
  final Map<String, ({int? created, int? modified, int? accessed})> dates =
      <String, ({int? created, int? modified, int? accessed})>{};
  int done = 0;
  _running = true;
  try {
    for (final FileInfo file in files) {
      final DateTime now = DateTime.now();
      if (!_exists(file)) {
        failures.add(
          RenameFailure(
            original: file.path,
            message: tr(AppL10n.dialogFileNotExist),
          ),
        );
        done++;
        continue;
      }
      void onError(Object error) => failures.add(
        RenameFailure(original: file.path, message: error.toString()),
      );
      final ({int? created, int? modified, int? accessed}) next = (
        created: _writeTime(
          file,
          dateText: property.createdDate,
          checked: property.createdDateChecked,
          property: property,
          original: _original(file.created, now),
          write: setCtime,
          onError: onError,
        ),
        modified: _writeTime(
          file,
          dateText: property.modifiedDate,
          checked: property.modifiedDateChecked,
          property: property,
          original: _original(file.modified, now),
          write: setMtime,
          onError: onError,
        ),
        accessed: _writeTime(
          file,
          dateText: property.accessedDate,
          checked: property.accessedDateChecked,
          property: property,
          original: _original(file.accessed, now),
          write: setAtime,
          onError: onError,
        ),
      );
      if (next.created != null ||
          next.modified != null ||
          next.accessed != null) {
        dates[file.id] = next;
      }
      done++;
      updateDateModifyProgress(handle, done: done, total: total);
    }
    if (dates.isNotEmpty) {
      ref.read(fileListProvider.notifier).applyDates(dates);
      // 只有真写了时间的才算「修改日期」：文件不存在、三项都没改的那几条不算。
      unawaited(
        AppStats.record(StatAction.date, <String>[
          for (final FileInfo file in files)
            if (dates.containsKey(file.id)) file.path,
        ]),
      );
    }
    finishDateModifyNotification(
      handle,
      total: total,
      done: done,
      failures: failures,
    );
  } finally {
    _running = false;
  }
}

bool _exists(FileInfo file) => file.isDir
    ? Directory(file.path).existsSync()
    : File(file.path).existsSync();

DateTime _original(int? milliseconds, DateTime fallback) => milliseconds == null
    ? fallback
    : DateTime.fromMillisecondsSinceEpoch(milliseconds);

typedef _WriteTime = void Function({
  required String filePath,
  required PlatformInt64 time,
});

int? _writeTime(
  FileInfo file, {
  required String dateText,
  required bool checked,
  required DateProperty property,
  required DateTime original,
  required _WriteTime write,
  required void Function(Object error) onError,
}) {
  if (!checked || dateText.trim().isEmpty) return null;
  final DateTime? date = property.selfAdjust
      ? original.addSingleUnit(
          property.dateUnit,
          property.diffType == DateDiffType.add
              ? property.interval
              : -property.interval,
        )
      : _finalDate(dateText, property, original);
  if (date == null) return null;
  try {
    // Rust 侧 set_ctime / set_mtime / set_atime 接收的是 Unix 秒。
    final int timestamp = date.millisecondsSinceEpoch ~/ 1000;
    write(filePath: file.path, time: timestamp);
    return date.millisecondsSinceEpoch;
  } catch (e) {
    onError(e);
    return null;
  }
}

/// 把输入框里的日期合到文件原有时间上。抽出来纯函数化，便于对照旧版语义。
DateTime? _finalDate(String input, DateProperty property, DateTime original) {
  DateTime? parsed = DateTime.tryParse(input.trim());
  if (parsed == null) return null;
  final int interval = property.diffType == DateDiffType.add
      ? property.interval
      : -property.interval;

  if (property.fullReplace) {
    // 「0000」是占位符，真要整段替换时按系统能接受的最早年份写。
    if (parsed.year == 0) parsed = parsed.copyWith(year: 1970);
    return interval == 0
        ? parsed
        : parsed.addSingleUnit(property.dateUnit, interval);
  }

  final bool useOriginalDate = parsed.year == 0;
  final bool useOriginalTime = _isZeroTime(parsed);
  final int year = useOriginalDate ? original.year : parsed.year;
  final int month = useOriginalDate ? original.month : parsed.month;
  final int day = useOriginalDate ? original.day : parsed.day;
  final int hour = useOriginalTime ? original.hour : parsed.hour;
  final int minute = useOriginalTime ? original.minute : parsed.minute;
  final int second = useOriginalTime ? original.second : parsed.second;

  final bool isDateUnit = switch (property.dateUnit) {
    DateTimeUnit.year || DateTimeUnit.month || DateTimeUnit.day => true,
    DateTimeUnit.hour || DateTimeUnit.minute || DateTimeUnit.second => false,
  };
  // 被占位符顶掉的那一段本身就不该再被间隔挪动。
  final int step =
      (useOriginalDate && isDateUnit) || (useOriginalTime && !isDateUnit)
      ? 0
      : interval;
  final DateTime result = DateTime(year, month, day, hour, minute, second);
  return step == 0 ? result : result.addSingleUnit(property.dateUnit, step);
}

bool _isZeroTime(DateTime time) =>
    time.hour == 0 && time.minute == 0 && time.second == 0;
