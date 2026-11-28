import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/model/advance.dart';
import 'package:once_power/provider/advance.dart';

int _serial = 0;

/// 菜单 id：时间戳打底，再拼一个进程内自增。
///
/// id 是菜单的唯一键（更新、删除、序号分组都按它找），只靠时间的话连点两次
/// 「确认」可能落在同一微秒，两条规则会互相覆盖。
String advanceMenuId() {
  _serial++;
  return '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
      '${_serial.toRadixString(36)}';
}

/// 三个弹窗「确认」按钮共用的一段：把填好的内容写进菜单列表。
///
/// [previous] 是这个弹窗上一次确认时生成的 id：
/// - 为空：第一次确认，新增一条；
/// - 不为空：改刚刚加的那一条。
///
/// 「确认」不会关闭弹窗（关闭是「确认并关闭」的事），用户会一边看着后面的
/// 列表一边微调参数、反复点确认。每次都新增的话，点两下就多出一条一模一样
/// 的规则，所以这里按 [previous] 决定是加还是改。
///
/// 返回值是本次的 id，调用方要存回弹窗自己的状态里。
String completeAdvanceMenu(
  WidgetRef ref, {
  required String? previous,
  required AdvanceMenuModel Function(String id) build,
}) {
  final bool exists = previous != null;
  final String id = previous ?? advanceMenuId();
  final AdvanceMenuModel menu = build(id);
  final AdvanceMenuList menus = ref.read(advanceMenuListProvider.notifier);
  if (exists) {
    menus.update(menu);
  } else {
    menus.add(menu);
  }
  return id;
}
