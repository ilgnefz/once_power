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
