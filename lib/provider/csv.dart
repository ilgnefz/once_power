import 'package:once_power/model/csv.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'csv.g.dart';

/// 上传文件解析出来的「原名 → 新名」映射表。
///
/// 非空即代表当前处于 CSV 改名模式：底部按钮高亮，重命名结果只按这张表算。
@riverpod
class CSVData extends _$CSVData {
  @override
  List<CSVRenameInfo> build() => <CSVRenameInfo>[];

  void update(List<CSVRenameInfo> value) => state = value;

  /// 改表格里某一行某一列（[flag] 为 A / B）。条目是不可变的，整条替换。
  void updateOne(int index, String flag, String value) {
    final List<CSVRenameInfo> list = List<CSVRenameInfo>.from(state);
    final CSVRenameInfo old = list[index];
    list[index] = flag == 'A'
        ? CSVRenameInfo(nameA: value, nameB: old.nameB)
        : CSVRenameInfo(nameA: old.nameA, nameB: value);
    state = list;
  }

  void clear() => state = <CSVRenameInfo>[];
}

/// 用哪一列当「原名」去匹配文件：A（默认）或 B。
@riverpod
class CSVNameColumn extends _$CSVNameColumn {
  @override
  String build() => 'A';

  void update(String value) => state = value;
}

/// 改名时是否去掉扩展名。
@riverpod
class DeleteExtension extends _$DeleteExtension {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

/// 匹配时把扩展名一起算进原名。
@riverpod
class MatchExtension extends _$MatchExtension {
  @override
  bool build() => false;

  void toggle() => state = !state;
}
