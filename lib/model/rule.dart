import 'package:once_power/enmu/date.dart';
import 'package:once_power/enmu/rule.dart';

/// 条件分组的一条规则：`[字段] [比较] [值] → 组名`。
///
/// 可变字段而不是 `copyWith`：一整排下拉 / 输入框各自改自己那一格，弹窗里
/// 直接改对象最省事；真正要固化成不可变的是存进文件的组名，不是这个草稿。
class GroupRule {
  GroupRule({
    required this.info,
    this.operator = CompareOperator.contain,
    this.value = '',
    this.group = '',
  });

  InfoType info;
  CompareOperator operator;
  String value;
  String group;
}

/// 条件过滤的一条规则：`[字段] [比较] [值] → 移除 / 选中 / 取消选中`。
///
/// 和 [GroupRule] 一样是可变的草稿 —— 一排下拉和输入框各自改自己那一格，
/// 点了保存才真正作用到列表上。
class FilterRule {
  FilterRule({
    required this.info,
    this.operator = CompareOperator.contain,
    this.value = '',
    this.action = FilterAction.remove,
  });

  InfoType info;
  CompareOperator operator;
  String value;
  FilterAction action;
}

/// 日期分组的选项：取哪个日期，再按年 / 月 / 日 / 星期拼成组名。
class DateGroupInfo {
  DateGroupInfo({
    this.type = DateType.created,
    this.year = true,
    this.month = true,
    this.day = false,
    this.week = false,
  });

  DateType type;
  bool year;
  bool month;
  bool day;
  bool week;
}
