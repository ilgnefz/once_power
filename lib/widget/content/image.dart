import 'package:flutter_avif/flutter_avif.dart';
import 'package:material_ui/material_ui.dart';

/// 给路径加上文件 id 参与缓存键：重命名后路径可能被另一个文件占用，
/// 只按路径做 key 会命中旧文件的解码结果。
class FileImageWithKey extends FileImage {
  const FileImageWithKey(super.file, this.cacheKey);

  final String cacheKey;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FileImageWithKey &&
        other.file.path == file.path &&
        other.cacheKey == cacheKey &&
        other.scale == scale;
  }

  @override
  int get hashCode => Object.hash(file.path, cacheKey, scale);
}

/// 同上，avif 走的是 `flutter_avif` 的 provider，也要把 id 带进缓存键。
class FileAvifImageWithKey extends FileAvifImage {
  const FileAvifImageWithKey(super.file, this.cacheKey, {super.scale});

  final String cacheKey;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FileAvifImageWithKey &&
        other.file.path == file.path &&
        other.cacheKey == cacheKey &&
        other.scale == scale;
  }

  @override
  int get hashCode => Object.hash(file.path, cacheKey, scale);
}
