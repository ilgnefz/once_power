import 'dart:convert';
import 'dart:io';

import 'package:once_power/model/file.dart';
import 'package:once_power/src/rust/api/model.dart';

/// 把文件名列表拼成导出行：`原文件名, `（新名一列留空，供用户填完再导回）。
///
/// 保留逗号后的空列是必要的：CSV 导入侧要求每行恰好两列，只写原名会被判为
/// 不合规。带扩展名时用 [FileInfoExtension] 的 fullOldName，目录（ext 为空）
/// 和没有扩展名的文件天然只写名字，不会多个点。
String buildExportContent(
  Iterable<FileInfo> files, {
  required bool includeExt,
}) {
  final StringBuffer buffer = StringBuffer();
  for (final FileInfo file in files) {
    final String a = includeExt ? file.fullOldName : file.name;
    buffer.writeln('$a, ');
  }
  return buffer.toString();
}

/// 把 [content] 写到 [path]，编码 UTF-8。
///
/// 选保存路径的功能暂未接入，这个函数先把落盘逻辑收口：等路径来源确定后
/// 调用方直接传路径进来即可，不用再碰拼接 / 编码。
Future<void> writeExportFile(String path, String content) async {
  await File(path).writeAsString(content, encoding: utf8);
}
