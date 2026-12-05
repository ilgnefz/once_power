import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/constant/extension.dart';
import 'package:once_power/constant/key.dart';
import 'package:once_power/provider/scan.dart';
import 'package:once_power/service/storage.dart';
import 'package:once_power/src/rust/api/file.dart' as rust;
import 'package:once_power/src/rust/api/model.dart';

/// 分批大小：批内并行解析、批间保序。
///
/// Rust 侧是「整批 par_iter 跑完 → 才开始逐条 sink.add」，所以这个数字直接决定
/// 进度条一次能跳多少：128 会看到「停一下 +128」，16 大约是十几地涨。
/// 再小就没什么并行度了（设 1 是严格串行），调大只影响大目录的整体耗时。
///
/// 只用于 [scanFineCount] 之后的条目 —— 前 50 条走一批一个，见 [scanFineCount]。
const int scanChunkSize = 16;

/// 前多少条「一批一个」。
///
/// 列表高度装得下的大概就是这五十条：前 50 条一条一条解析，列表里就能一条
/// 一条冒出来，用户拖进来立刻看到东西；第 50 条之后的条目早就滚出可视区了，
/// 再细粒度也没人看，直接按 [scanChunkSize] 大批判处理换吞吐。
///
/// 代价只是 50 次「单条 par_iter」，相对整个扫描可以忽略。
const int scanFineCount = 50;

/// 拖入 / 选择之后的统一入口：先滤掉 ini、以及（除非用户开了
/// [AppKeys.keepLnk]）lnk 这类不参与扫描的后缀，再交给 [scanProvider] 起任务
/// （UI 只看 provider 的状态）。
///
/// [added] 是用户添加的条目数（一个文件夹算 1 个），不传就按过滤后的条数算。
/// [note] 是附加在读取成功卡片后面的一行（日志恢复用它报告跳过了几个文件）。
///
/// 返回是否真的起了读取任务：全被黑名单滤掉时不启动，调用方得自己收尾。
bool getFileInfo(
  WidgetRef ref,
  List<String> paths, {
  int? added,
  String? note,
}) {
  final List<String> effective = filterPaths(
    paths,
    keepLnk: StorageService.getBoolDefault(AppKeys.keepLnk),
  );
  if (effective.isEmpty) return false;
  ref
      .read(scanProvider.notifier)
      .start(effective, added: added ?? effective.length, note: note);
  return true;
}

/// 只取后缀并统一小写；没有后缀的返回空串。
///
/// 仅用于过滤黑名单，所以这里统一小写；Rust 侧 `FileInfo.ext` 保留原始大小写
/// （`photo.JPG` → `JPG`），不用这个函数。
///
/// 点开头且只有一个点的文件（`.png`、`.gitignore`）按「无名称 + 后缀」处理，
/// 口径与 Rust 侧 `split_name_ext` 一致，否则过滤黑名单会漏掉 `.lnk` 这种写法。
///
/// 不能用 `path.extension`：它保留原大小写，而黑名单是小写的，
/// `Setup.LNK` 会漏过去。
String extOf(String path) {
  final String name = path.replaceAll(r'\', '/').split('/').last;
  final int dot = name.lastIndexOf('.');
  if (dot < 0 || dot == name.length - 1) return '';
  return name.substring(dot + 1).toLowerCase();
}

/// 黑名单在 Dart 侧就滤掉，省一次 FFI 和一次 metadata()。
/// 相对顺序保持不变 —— 列表顺序就是用户拖入的顺序。
///
/// [keepLnk] 为真时，lnk 从黑名单里放行；ini 始终过滤。
List<String> filterPaths(List<String> paths, {bool keepLnk = false}) {
  final List<String> result = <String>[];
  for (final String path in paths) {
    final String ext = extOf(path);
    if (!AppExtension.filter.contains(ext) || (keepLnk && ext == 'lnk')) {
      result.add(path);
    }
  }
  return result;
}

/// 建 Rust 扫描流。`rules` 是当次快照：改分类只影响之后新添加的文件。
///
/// [chunkSize] 由调用方按批次给：前几条要细（1），后面的要大（[scanChunkSize]）。
Stream<FileInfo> scanFiles(
  List<String> paths, {
  int chunkSize = scanChunkSize,
}) => rust.getFileInfo(
  paths: paths,
  rules: AppExtension.rules,
  chunkSize: chunkSize,
);
