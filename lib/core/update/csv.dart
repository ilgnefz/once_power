import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/core/notification.dart';
import 'package:once_power/model/csv.dart';
import 'package:once_power/provider/csv.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:path/path.dart' as p;

/// 解析逗号分隔的 CSV 文本：每行 `原名, 新名`。
///
/// 这里只接文本内容 —— 选文件那步暂时没接，等能选文件时把读到的字符串
/// 传进来即可，解析规则与旧项目一致。
List<CSVRenameInfo> decodeCSVData(String content) {
  final List<String> lines = content.trim().split('\n');
  // 旧版用「每行都恰好两列」当合规判断，照搬。
  if (!lines.every((String e) => e.split(',').length == 2)) {
    showCSVDecodeErrorNotification();
    return <CSVRenameInfo>[];
  }
  final List<CSVRenameInfo> list = <CSVRenameInfo>[];
  for (final String line in lines) {
    final List<String> temp =
        line.split(',').map((String e) => e.trim()).toList();
    list.add(CSVRenameInfo(nameA: temp[0], nameB: temp[1]));
  }
  return list;
}

/// 解析本软件生成的日志文件：每行 `原名 <=====> 新名`，取两端的文件名部分。
List<CSVRenameInfo> decodeLogData(String content) {
  final List<CSVRenameInfo> list = <CSVRenameInfo>[];
  for (final String line in content.split('\n')) {
    if (!line.contains(' <=====> ')) continue;
    final List<String> parts = line.split(' <=====> ');
    list.add(
      CSVRenameInfo(
        nameA: p.basename(parts.first),
        nameB: p.basename(parts.last),
      ),
    );
  }
  if (list.isEmpty) showLogDecodeErrorNotification();
  return list;
}

/// 暂不能选文件：按当前勾选文件造一份「已上传」的 CSV 文本。
///
/// 每行为 `原名, 原名_new`，走完解析 → 填表 → 重算的整条链路，
/// 将来接上选文件后删掉这里、改用真实内容即可。
String fakeCSVContent(List<FileInfo> files) {
  final StringBuffer buffer = StringBuffer();
  for (final FileInfo file in files) {
    // 逗号 / 换行会让下面按逗号分列的解析把自己造的假数据判成非法。
    if (!file.checked || file.name.contains(',') || file.name.contains('\n')) {
      continue;
    }
    buffer.writeln('${file.name}, ${file.name}_new');
  }
  return buffer.toString();
}

/// 按 CSV 映射重算列表里的新名称。
///
/// 对齐旧项目规则：
/// - 没勾选的文件复位成原名 / 原扩展名；
/// - 用当前列（A 或 B）的原名去匹配，命中后取另一列；
/// - 「删扩展名」「匹配扩展名」两个开关影响匹配用的 key 和写回的拆分。
/// 用索引表代替旧版逐条 `firstWhere`，重复原名时同样取第一条。
void cSVUpdateName(WidgetRef ref) =>
    cSVUpdateNameBy(ProviderScope.containerOf(ref.context, listen: false));

/// 同上，但用 [ProviderContainer]：重算入口 [updateNameBy] 拿的是容器，
/// 防抖定时器里 widget 可能已经销毁。
void cSVUpdateNameBy(ProviderContainer container) {
  final List<FileInfo> files = container.read(fileListProvider);
  final List<CSVRenameInfo> csvList = container.read(cSVDataProvider);
  final bool isA = container.read(cSVNameColumnProvider) == 'A';
  final bool deleteExtension = container.read(deleteExtensionProvider);
  final bool matchExtension = container.read(matchExtensionProvider);

  final Map<String, String> lookup = <String, String>{};
  for (final CSVRenameInfo info in csvList) {
    lookup.putIfAbsent(isA ? info.nameA : info.nameB, () {
      return isA ? info.nameB : info.nameA;
    });
  }

  final Map<String, String> names = <String, String>{};
  final Map<String, String> exts = <String, String>{};
  for (final FileInfo file in files) {
    if (!file.checked) {
      names[file.id] = file.name;
      exts[file.id] = file.ext;
      continue;
    }
    String extension = deleteExtension ? '' : file.ext;
    String name = file.name;
    if (matchExtension && extension.isNotEmpty) name = '$name.$extension';
    final String? mapped = lookup[name];
    if (mapped != null) name = mapped;
    if (matchExtension) {
      final List<String> parts = name.split('.');
      extension = name.contains('.') ? parts.last : '';
      name = parts.first;
    }
    names[file.id] = name;
    exts[file.id] = extension;
  }
  container.read(fileListProvider.notifier).updateRenamed(
    names: names,
    exts: exts,
  );
}
