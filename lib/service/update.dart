import 'dart:convert';

import 'package:once_power/constant/text.dart';
import 'package:once_power/network/client.dart';
import 'package:once_power/service/package.dart';

/// 一次版本检查的结果。
sealed class UpdateResult {
  const UpdateResult();
}

/// 有新版本：带上最新版本号和这一版的更新说明。
class UpdateAvailable extends UpdateResult {
  const UpdateAvailable(this.version, this.notes);

  final String version;
  final List<String> notes;
}

/// 已经是最新版本。
class UpdateLatest extends UpdateResult {
  const UpdateLatest(this.version);

  final String version;
}

/// 拉取或解析失败，[message] 直接显示在弹窗里。
class UpdateFailed extends UpdateResult {
  const UpdateFailed(this.message);

  final String message;
}

/// 拉取 `version.json` 和当前版本比较。
///
/// 中文简体走 Gitee（国内直连更稳），其他语言走 GitHub；两边的文件结构一样，
/// 都是 `{"info": [{"version": "3.2.5", "description": [...]}]}`，第一条最新。
Future<UpdateResult> checkForUpdate({required bool useGitee}) async {
  final NetResponse response = await getText(
    Uri.parse(useGitee ? AppText.giteeUrl : AppText.githubUrl),
    receiveTimeout: const Duration(seconds: 10),
  );
  if (response.error != null) return UpdateFailed(response.error!);
  final int? status = response.status;
  if (status != null && (status < 200 || status >= 300)) {
    return UpdateFailed('HTTP $status');
  }
  try {
    final Map<String, dynamic> json =
        jsonDecode(response.body) as Map<String, dynamic>;
    final List<dynamic> info = json['info'] as List<dynamic>;
    if (info.isEmpty) return const UpdateFailed('empty version info');
    final Map<String, dynamic> latest = info.first as Map<String, dynamic>;
    final String version = latest['version'] as String;
    final List<String> notes = <String>[
      for (final dynamic note in latest['description'] as List<dynamic>)
        '$note',
    ];
    final String current = PackageService.getVersion();
    if (_versionCode(version) > _versionCode(current)) {
      return UpdateAvailable(version, notes);
    }
    return UpdateLatest(current);
  } catch (error) {
    return UpdateFailed('$error');
  }
}

/// 只比 `x.y.z` 三段，够用；段数不足按 0 补。
int _versionCode(String version) {
  final List<int> parts = <int>[
    for (final String part in version.split('.')) int.tryParse(part) ?? 0,
  ];
  while (parts.length < 3) {
    parts.add(0);
  }
  return parts[0] * 1000000 + parts[1] * 1000 + parts[2];
}
