import 'package:flutter/foundation.dart';
import 'package:once_power/enmu/tv.dart';
import 'package:once_power/model/tv.dart';

/// 从「没有季标记」的文件名里取裸集号：`01.mp4` → 1、`EP02.mkv` → 2、
/// `第03集.mp4` → 3。取不到返回 null。
///
/// 只认 1~3 位数字，避免把 `2024`（年份）、`1080`（分辨率）当成集号。
final RegExp _looseEpisodePattern = RegExp(
  r'(?:^|[._\s(\[-])(?:[Ee][Pp]?\.?|第)?\s*(\d{1,3})(?=[._\s\]集话話]|$)',
);

int? looseEpisode(String name) {
  final RegExpMatch? match = _looseEpisodePattern.firstMatch(name.trim());
  if (match == null) return null;
  return int.tryParse(match.group(1)!);
}

/// 一个「疑似把几季放在同一个文件夹」的组。
@immutable
class TVMixHint {
  const TVMixHint({
    required this.groupId,
    required this.folderName,
    required this.fileCount,
    required this.perSeason,
  });

  /// 原分组 id（`other|<文件夹路径>`）。
  final String groupId;

  /// 文件夹名，用作拆分弹窗里的默认剧名。
  final String folderName;
  final int fileCount;

  /// 从集号序列推断出的每季集数（第一次「回到开头」的位置）。
  final int perSeason;
}

/// 检测一个组是不是疑似多季混放。
///
/// 只认一种明确信号：集号从 1（或 0）开始严格递增一段之后，又回到 1~3 的
/// 小数字。总集数集、特别篇、不同字幕组重复都会让序列乱掉，那种情况宁可
/// 漏报，也不要打扰用户。只检测不修改，返回 null 就当没事。
TVMixHint? detectMixedSeason(TVGroup group) {
  // 只有「按父文件夹归组、文件名解析不出片名」的那一类才需要猜；
  // 正常的剧集组里文件自带 SxxExx，本来就已经分好季了。
  if (group.kind != TVKind.other) return null;
  final List<TVEpisode> episodes = group.episodes;
  if (episodes.length < 4) return null;

  final List<int> values = <int>[];
  for (final TVEpisode episode in episodes) {
    final int? number = looseEpisode(episode.file.name);
    if (number == null) return null;
    values.add(number);
  }
  // 第一段必须从 1（或 0 起算的日剧）开始。
  if (values.first > 1) return null;

  int i = 1;
  while (i < values.length && values[i] > values[i - 1]) {
    i++;
  }
  if (i == values.length) return null;
  // 第一段太短或长得离谱都不像一季；回退处也得真的回到开头。
  if (i < 2 || i > 60) return null;
  if (values[i] > 3) return null;
  // 回退后至少还有两个文件，才像「第二季」而不是单个总集数集。
  if (values.length - i < 2) return null;

  return TVMixHint(
    groupId: group.id,
    folderName: group.title,
    fileCount: values.length,
    perSeason: i,
  );
}

/// 按「每季 N 集」把一组切成若干季，返回 `文件 id → 新分组 id`。
///
/// 只生成映射，不碰真实文件。调用方把它并进 `TVLayout.moved`，
/// `buildTVGroups` 自然会按新 id 重新分组；新组的标题 / 季数从 id 还原。
/// 组内顺序沿用文件列表的当前顺序，所以改名时 `i + 1` 正好是这一季的集号。
Map<String, String> buildSeasonMoves(
  TVGroup group, {
  required String title,
  required int perSeason,
  TVKind kind = TVKind.series,
}) {
  final Map<String, String> moves = <String, String>{};
  if (perSeason < 1) return moves;
  final String cleanTitle = title.trim();
  if (cleanTitle.isEmpty) return moves;
  for (int i = 0; i < group.episodes.length; i++) {
    final int season = i ~/ perSeason + 1;
    moves[group.episodes[i].file.id] = TVGroup.idOf(kind, cleanTitle, season);
  }
  return moves;
}
