import 'package:once_power/model/date.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'date.g.dart';

/// 日期页的表单状态。和旧版一样只在页面存活期间保留：退出再进来是干净的。
@riverpod
class FileDateProperty extends _$FileDateProperty {
  @override
  DateProperty build() => const DateProperty();

  void update(DateProperty value) => state = value;
}
