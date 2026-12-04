import 'package:once_power/enmu/date.dart';
import 'package:once_power/enmu/rule.dart';

/// 条件分组的一条规则：`[字段] [比较] [值] → 组名`。
///
/// 可变字段而不是 `copyWith`：一整排下拉 / 输入框各自改自己那一格，弹窗里
/// 直接改对象最省事；真正要固化成不可变的是存进文件的组名，不是这个草稿。
class GroupRule({
  required var InfoType info,
  var CompareOperator operator = .contain,
  var String value = '',
  var String group = '',
});

/// 条件过滤的一条规则：`[字段] [比较] [值] → 移除 / 选中 / 取消选中`。
///
/// 和 [GroupRule] 一样是可变的草稿 —— 一排下拉和输入框各自改自己那一格，
/// 点了保存才真正作用到列表上。
class FilterRule({
  required var InfoType info,
  var CompareOperator operator = .contain,
  var String value = '',
  var FilterAction action = .remove,
});

/// 日期分组的选项：取哪个日期，再按年 / 月 / 日 / 星期拼成组名。
class DateGroupInfo({
  var DateType type = .created,
  var bool year = true,
  var bool month = true,
  var bool day = false,
  var bool week = false,
});
