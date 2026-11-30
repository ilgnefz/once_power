import 'package:easy_localization/easy_localization.dart';
import 'package:once_power/constant/l10n.dart';

enum DateType { created, modified, accessed, exif, earliest, latest }

extension DateTypeExtension on DateType {
  String get label {
    switch (this) {
      case DateType.created:
        return tr(AppL10n.created);
      case DateType.modified:
        return tr(AppL10n.modified);
      case DateType.accessed:
        return tr(AppL10n.accessed);
      case DateType.exif:
        return tr(AppL10n.captured);
      case DateType.earliest:
        return tr(AppL10n.earliest);
      case DateType.latest:
        return tr(AppL10n.latest);
    }
  }

  bool get isCreated => this == DateType.created;
  bool get isModified => this == DateType.modified;
  bool get isAccessed => this == DateType.accessed;
  bool get isExif => this == DateType.exif;
  bool get isEarliest => this == DateType.earliest;
  bool get isLatest => this == DateType.latest;
}

enum WeekdayStyle {
  hidden(-1),
  chineseShort(0),
  chineseLong(1),
  japanese(2),
  english(3);

  final int value;
  const WeekdayStyle(this.value);
}

extension WeekdayStyleExtension on WeekdayStyle {
  String get label {
    switch (this) {
      case WeekdayStyle.hidden:
        return tr(AppL10n.dateSeparateHidden);
      case WeekdayStyle.chineseShort:
        return '周一';
      case WeekdayStyle.chineseLong:
        return '星期一';
      case WeekdayStyle.japanese:
        return '月曜日';
      case WeekdayStyle.english:
        return 'Monday';
    }
  }
}

final List<List<String>> weekdayNames = [
  ['周一', '星期一', '月曜日', 'Monday'],
  ['周二', '星期二', '火曜日', 'Tuesday'],
  ['周三', '星期三', '水曜日', 'Wednesday'],
  ['周四', '星期四', '木曜日', 'Thursday'],
  ['周五', '星期五', '金曜日', 'Friday'],
  ['周六', '星期六', '土曜日', 'Saturday'],
  ['周日', '星期日', '日曜日', 'Sunday'],
];

enum RuleDate { yMD, ym, y }

extension RuleDateExtension on RuleDate {
  String get label {
    switch (this) {
      case RuleDate.yMD:
        return 'YMD';
      case RuleDate.ym:
        return 'YM';
      case RuleDate.y:
        return 'Y';
    }
  }

  bool get isYMD => this == RuleDate.yMD;
  bool get isYM => this == RuleDate.ym;
  bool get isY => this == RuleDate.y;
}

enum RuleDateSeparator { none, chinese, space, dash, underscore, dot }

extension RuleDateSeparatorExtension on RuleDateSeparator {
  String get label {
    switch (this) {
      case RuleDateSeparator.none:
        return tr(AppL10n.dateSeparateNone);
      case RuleDateSeparator.chinese:
        return '年月日';
      case RuleDateSeparator.space:
        return tr(AppL10n.dateSeparateSpace);
      case RuleDateSeparator.dash:
        return '-';
      case RuleDateSeparator.underscore:
        return '_';
      case RuleDateSeparator.dot:
        return '.';
    }
  }
}
