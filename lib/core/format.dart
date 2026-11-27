/// 展示用的格式化函数：只负责把元信息变成人类可读的字符串，不做任何解析。
library;

/// 1023 B / 1.5 KB / 12.34 MB / 1.23 GB
///
/// [bytes] 是 Rust 侧 `u64`，经 FRB 过桥后是 [BigInt]，所以这里不接收 int。
String formatFileSize(BigInt bytes) {
  const List<String> units = <String>['KB', 'MB', 'GB', 'TB'];
  final double raw = bytes.toDouble();
  if (raw < 1024) return '$bytes B';

  double size = raw / 1024;
  int unit = 0;
  while (size >= 1024 && unit < units.length - 1) {
    size /= 1024;
    unit++;
  }
  // 与旧版一致：KB 保留一位小数，其余两位。
  return '${size.toStringAsFixed(unit == 0 ? 1 : 2)} ${units[unit]}';
}

/// 毫秒时间戳 → `2026-11-26 23:41:05`。
///
/// Rust 侧的 created / modified / accessed / capture 都是毫秒；为 null 时给一个
/// 占位符，免得 tooltip 里出现半行空白。
///
/// [utc] 只给「拍摄时间」用：EXIF 里存的是相机本地墙上时间，Rust 解析时按 UTC
/// 编码成时间戳（见 `av.rs::parse_capture`），所以取回来也要按 UTC 显示，才是
/// 相机上看到的那个时刻。文件系统时间是真的 epoch，走本地时区。
String formatDateTime(int? milliseconds, {bool utc = false}) {
  if (milliseconds == null) return '—';
  final DateTime time = DateTime.fromMillisecondsSinceEpoch(
    milliseconds,
    isUtc: utc,
  );
  String two(int v) => v.toString().padLeft(2, '0');
  return '${time.year}-${two(time.month)}-${two(time.day)} '
      '${two(time.hour)}:${two(time.minute)}:${two(time.second)}';
}
