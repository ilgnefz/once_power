import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/provider/organize.dart';
import 'package:once_power/provider/switch.dart';
import 'package:once_power/src/rust/api/model.dart';

import '../organize.dart' show OrganizeDateOptions, planOrganizeFolders;

/// 整理模式专用：算出「文件 → 目标文件夹」并整表写进预览 provider。
///
/// 和 `organize()` 实际搬移共用同一套 [planOrganizeFolders]，所以预览看到的
/// 文件夹就是点「应用」后文件会去的地方。配置不全（目标没填、组/类型映射
/// 为空）时 targets 是空的，列表保持显示当前文件夹。
void organizePreviewBy(ProviderContainer container) {
  final List<FileInfo> files = container.read(sortListProvider);
  final Map<String, String> targets = <String, String>{};
  final OrganizeDateOptions dateOptions = (
    type: container.read(organizeDateTypeProvider),
    shape: container.read(organizeDateShapeProvider),
    separate: container.read(organizeDateSeparatorProvider),
  );
  planOrganizeFolders(
    container.read(currentOrganizeProvider),
    container.read(targetFolderProvider),
    container.read(groupFoldersProvider),
    container.read(typeFoldersProvider),
    dateOptions,
    files,
    targets,
  );
  container.read(organizePreviewProvider.notifier).replace(targets);
}
