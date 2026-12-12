import 'package:once_power/model/upload.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'upload.g.dart';

/// 前缀输入框上传的 txt：按行取用，输入框里只显示文件名。
///
/// 不持久化：这是本次运行的一批数据，重开软件就没了（和旧版一致）。
@riverpod
class PrefixUploadMark extends _$PrefixUploadMark {
  @override
  UploadMarkInfo? build() => null;

  void set(UploadMarkInfo info) => state = info;

  void clear() => state = null;
}

@riverpod
class SuffixUploadMark extends _$SuffixUploadMark {
  @override
  UploadMarkInfo? build() => null;

  void set(UploadMarkInfo info) => state = info;

  void clear() => state = null;
}
