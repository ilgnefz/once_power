int _serial = 0;

/// 生成本地唯一 id：菜单、预设都用它做键。
///
/// 时间戳打底，再拼一个进程内自增：只靠时间的话连点两次「确认」可能落在
/// 同一微秒，两条规则会互相覆盖。
String generateId() {
  _serial++;
  return '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
      '${_serial.toRadixString(36)}';
}
