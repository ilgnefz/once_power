/// CSV / 日志里的一行新旧名称映射。
///
/// [nameA] 是原列（默认 A 列），[nameB] 是新列（默认 B 列）。列可互换，
/// 具体哪列当「原名」由 [CSVNameColumn] 决定。
class CSVRenameInfo {
  String nameA;
  String nameB;

  CSVRenameInfo({required this.nameA, required this.nameB});

  @override
  String toString() => 'CSVRenameInfo(nameA: $nameA, nameB: $nameB)';
}
