import 'dart:math' as math;

import 'package:once_power/constant/key.dart';
import 'package:once_power/service/storage.dart';
import 'package:path/path.dart' as p;

class NormalInfo({
  required final String match,
  required final String modify,
  required final bool isLength,
  required final bool ignoreCase,
}) {
  @override
  String toString() =>
      'NormalInfo(match: $match, modify: $modify, isLength: $isLength, ignoreCase: $ignoreCase)';
}

/// 一条重命名落地后的结果：新的原名、新后缀、新完整路径。
///
/// 三项一起回写而不是逐条改：文件名的三处字段本来就同源，分开写会出现
/// 某一帧里「名字是新的、路径还是旧的」，列表就会闪。
class RenamedFile({
  required final String name,
  required final String ext,
  required final String path,
}) {
  @override
  String toString() => 'RenamedFile(name: $name, ext: $ext, path: $path)';
}

/// 「同名时自动重命名」的序列格式：前缀 + 序号 + 后缀。
///
/// 重命名和整理（搬进目标文件夹时重名）用的是同一套设置，所以两边共用这一份，
/// 免得改了设置页的位数只有一边生效。
class AutoFormat {
  const AutoFormat({
    required this.prefix,
    required this.digits,
    required this.suffix,
  });

  /// 从设置里读。位数存成 0 的话序号整段消失，重名时会一直算出同一个名字
  /// （死循环），兜底成至少 1 位。
  factory AutoFormat.load() => AutoFormat(
    prefix: StorageService.getString(AppKeys.autoRenamePrefix) ?? '_',
    digits: math.max(1, StorageService.getInt(AppKeys.autoRenameNum) ?? 2),
    suffix: StorageService.getString(AppKeys.autoRenameSuffix) ?? '',
  );

  final String prefix;
  final int digits;
  final String suffix;

  String at(int serial) =>
      '$prefix${serial.toString().padLeft(digits, '0')}$suffix';
}

/// 路径 → 「名字 + 后缀」，口径和 Rust 侧 `split_name_ext` 完全一致。
///
/// 不能用 `p.basenameWithoutExtension`：它把 `.gitignore` 当成「名字
/// .gitignore、没有后缀」，而扫描时 Rust 给的是「空名字 + 后缀 gitignore」。
/// 两边不一致的话，同一个文件改名前后的名字会莫名其妙地多出 / 少掉一个点。
RenamedFile splitPath(String path) {
  final String base = p.basename(path);
  final int dot = base.lastIndexOf('.');
  if (dot < 0) return RenamedFile(name: base, ext: '', path: path);
  // 以点结尾（`readme.`）：整段都是名字。
  if (dot + 1 == base.length) {
    return RenamedFile(name: base.substring(0, dot), ext: '', path: path);
  }
  // 点在最前：`.gitignore` → 空名字 + 后缀 gitignore。
  if (dot == 0) {
    return RenamedFile(name: '', ext: base.substring(1), path: path);
  }
  return RenamedFile(
    name: base.substring(0, dot),
    ext: base.substring(dot + 1),
    path: path,
  );
}
