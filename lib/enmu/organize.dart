import 'package:easy_localization/easy_localization.dart';
import 'package:once_power/constant/l10n.dart';

enum OrganizeMode { normal, group, type, top, date }

extension OrganizeModeExtension on OrganizeMode {
  bool get isNormal => this == OrganizeMode.normal;
  bool get isGroup => this == OrganizeMode.group;
  bool get isType => this == OrganizeMode.type;
  bool get isTop => this == OrganizeMode.top;
  bool get isDate => this == OrganizeMode.date;
}

enum OrganizeDate { ymd, ym, y, m }

extension OrganizeDateExtension on OrganizeDate {
  String get label {
    switch (this) {
      case OrganizeDate.ymd:
        return tr(AppL10n.yMD);
      case OrganizeDate.ym:
        return tr(AppL10n.yM);
      case OrganizeDate.y:
        return tr(AppL10n.y);
      case OrganizeDate.m:
        return tr(AppL10n.m);
    }
  }
}

enum OrganizeDateSeparate {
  none,
  chinese,
  chineseSpace,
  space,
  dash,
  underline,
}

extension OrganizeDateSeparateExtension on OrganizeDateSeparate {
  String get label {
    switch (this) {
      case OrganizeDateSeparate.none:
        return tr(AppL10n.dateSeparateNone);
      case OrganizeDateSeparate.chinese:
        return '年月日';
      case OrganizeDateSeparate.chineseSpace:
        return '年 月 日';
      case OrganizeDateSeparate.space:
        return tr(AppL10n.dateSeparateSpace);
      case OrganizeDateSeparate.dash:
        return '-';
      case OrganizeDateSeparate.underline:
        return '_';
    }
  }
}
