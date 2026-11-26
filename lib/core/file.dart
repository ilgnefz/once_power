import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/constant/extension.dart';
import 'package:once_power/provider/scan.dart';
import 'package:once_power/src/rust/api/file.dart' as rust;
import 'package:once_power/src/rust/api/model.dart';

/// 分批大小：批内并行解析、批间保序；128 是「少等待 + 不攒太多内存」的折中。
/// 设成 1 就是严格逐条串行（调试时用）。
const int scanChunkSize = 128;

/// 拖入 / 选择之后的统一入口：先滤掉 ini、lnk 这类不参与扫描的后缀，
/// 再交给 [scanProvider] 起任务（UI 只看 provider 的状态）。
///
/// [added] 是用户添加的条目数（一个文件夹算 1 个），不传就按过滤后的条数算。
void getFileInfo(WidgetRef ref, List<String> paths, {int? added}) {
  final List<String> effective = filterPaths(paths);
  if (effective.isEmpty) return;
  ref
      .read(scanProvider.notifier)
      .start(effective, added: added ?? effective.length);
}

/// 只取后缀并统一小写；点文件（`.gitignore`）和没有后缀的返回空串。
///
/// 不能用 `path.extension`：它保留原大小写，而黑名单是小写的，
/// `Setup.LNK` 会漏过去。Rust 侧的分类查表自己会 lowercase，这里只管过滤。
String extOf(String path) {
  final String name = path.replaceAll(r'\', '/').split('/').last;
  final int dot = name.lastIndexOf('.');
  if (dot <= 0 || dot == name.length - 1) return '';
  return name.substring(dot + 1).toLowerCase();
}

/// 黑名单在 Dart 侧就滤掉，省一次 FFI 和一次 metadata()。
/// 相对顺序保持不变 —— 列表顺序就是用户拖入的顺序。
List<String> filterPaths(List<String> paths) => <String>[
  for (final String path in paths)
    if (!AppExtension.filter.contains(extOf(path))) path,
];

/// 建 Rust 扫描流。`rules` 是当次快照：改分类只影响之后新添加的文件。
Stream<FileInfo> scanFiles(List<String> paths) => rust.getFileInfo(
  paths: paths,
  rules: AppExtension.rules,
  chunkSize: scanChunkSize,
);
