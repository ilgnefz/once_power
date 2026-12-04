import 'package:once_power/enmu/date.dart';

/// 「修改文件日期」页的参数。
///
/// 三个日期都是字符串：空串表示不动；`0000-01-01` 的日期位和
/// `00:00:00.000` 的时间位是占位符，表示沿用文件原有的那一部分。
class const DateProperty({
  final String createdDate = '',
  final bool createdDateChecked = true,
  final String modifiedDate = '',
  final bool modifiedDateChecked = true,
  final String accessedDate = '',
  final bool accessedDateChecked = true,
  final DateDiffType diffType = DateDiffType.add,
  final int interval = 0,
  final DateTimeUnit dateUnit = DateTimeUnit.day,
  final bool fullReplace = false,
  final bool selfAdjust = false,
}) {
  DateProperty copyWith({
    String? createdDate,
    bool? createdDateChecked,
    String? modifiedDate,
    bool? modifiedDateChecked,
    String? accessedDate,
    bool? accessedDateChecked,
    DateDiffType? diffType,
    int? interval,
    DateTimeUnit? dateUnit,
    bool? fullReplace,
    bool? selfAdjust,
  }) {
    return DateProperty(
      createdDate: createdDate ?? this.createdDate,
      createdDateChecked: createdDateChecked ?? this.createdDateChecked,
      modifiedDate: modifiedDate ?? this.modifiedDate,
      modifiedDateChecked: modifiedDateChecked ?? this.modifiedDateChecked,
      accessedDate: accessedDate ?? this.accessedDate,
      accessedDateChecked: accessedDateChecked ?? this.accessedDateChecked,
      diffType: diffType ?? this.diffType,
      interval: interval ?? this.interval,
      dateUnit: dateUnit ?? this.dateUnit,
      fullReplace: fullReplace ?? this.fullReplace,
      selfAdjust: selfAdjust ?? this.selfAdjust,
    );
  }
}
