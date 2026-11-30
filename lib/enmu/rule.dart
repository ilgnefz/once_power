import 'package:easy_localization/easy_localization.dart';
import 'package:once_power/constant/l10n.dart';

/// 条件分组里「拿什么去比」。
///
/// 只列用户能看见、能说清楚的字段：内存里的尺寸、格式之类放进条件里既难懂
/// 也没人用。日期字段单独标出来，好换成「早于 / 晚于」这类比较。
enum InfoType {
  name,
  newName,
  folder,
  extension,
  created,
  modified,
  accessed,
  captured,
}

extension InfoTypeExtension on InfoType {
  String get label {
    switch (this) {
      case InfoType.name:
        return tr(AppL10n.ruleName);
      case InfoType.newName:
        return tr(AppL10n.ruleNewName);
      case InfoType.folder:
        return tr(AppL10n.ruleFolder);
      case InfoType.extension:
        return tr(AppL10n.ruleExtension);
      case InfoType.created:
        return tr(AppL10n.created);
      case InfoType.modified:
        return tr(AppL10n.modified);
      case InfoType.accessed:
        return tr(AppL10n.accessed);
      case InfoType.captured:
        return tr(AppL10n.captured);
    }
  }

  /// 日期字段：只有它们能用「早于 / 晚于」。
  bool get isDate =>
      this == InfoType.created ||
      this == InfoType.modified ||
      this == InfoType.accessed ||
      this == InfoType.captured;
}

/// 比较方式。文本只能比包含 / 相等，日期还能比先后。
enum CompareOperator {
  contain,
  notContain,
  equal,
  notEqual,
  before,
  after,
  beforeOrEqual,
  afterOrEqual,
}

extension CompareOperatorExtension on CompareOperator {
  String get label {
    switch (this) {
      case CompareOperator.contain:
        return tr(AppL10n.ruleContain);
      case CompareOperator.notContain:
        return tr(AppL10n.ruleNotContain);
      case CompareOperator.equal:
        return tr(AppL10n.ruleEqual);
      case CompareOperator.notEqual:
        return tr(AppL10n.ruleNotEqual);
      case CompareOperator.before:
        return tr(AppL10n.ruleBefore);
      case CompareOperator.after:
        return tr(AppL10n.ruleAfter);
      case CompareOperator.beforeOrEqual:
        return tr(AppL10n.ruleBeforeOrEqual);
      case CompareOperator.afterOrEqual:
        return tr(AppL10n.ruleAfterOrEqual);
    }
  }

  /// 这个比较符只在日期字段下可选。
  bool get isDateOnly => switch (this) {
    CompareOperator.before ||
    CompareOperator.after ||
    CompareOperator.beforeOrEqual ||
    CompareOperator.afterOrEqual => true,
    _ => false,
  };
}

/// 自动分组：直接拿某个字段的取值当组名，不写条件。
enum AutoGroupType { folder, extension, type, date }

extension AutoGroupTypeExtension on AutoGroupType {
  String get label {
    switch (this) {
      case AutoGroupType.folder:
        return tr(AppL10n.autoFolder);
      case AutoGroupType.extension:
        return tr(AppL10n.autoExtension);
      case AutoGroupType.type:
        return tr(AppL10n.autoType);
      case AutoGroupType.date:
        return tr(AppL10n.autoDate);
    }
  }
}

/// 条件过滤命中之后做什么。
///
/// 和分组不同：分组是给文件贴个组名，过滤是直接动列表 —— 要么把命中的移
/// 出去，要么改它们的勾选状态。
enum FilterAction { remove, check, uncheck }

extension FilterActionExtension on FilterAction {
  String get label {
    switch (this) {
      case FilterAction.remove:
        return tr(AppL10n.filterRemove);
      case FilterAction.check:
        return tr(AppL10n.filterSelect);
      case FilterAction.uncheck:
        return tr(AppL10n.filterUnselect);
    }
  }
}
