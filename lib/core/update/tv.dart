import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/enmu/tv.dart';
import 'package:once_power/model/tv.dart';
import 'package:once_power/model/tv_info.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/provider/tv.dart';
import 'package:once_power/provider/tv_info.dart';
import 'package:once_power/src/rust/api/model.dart';

import 'normal.dart' show sanitizeName;

void tvUpdateName(WidgetRef ref) =>
    tvUpdateNameBy(ProviderScope.containerOf(ref.context, listen: false));

/// 影视模式的新名字从「选中的影视资料 + 这一组的文件」算出来：
///
/// - 剧集 / 番剧：`剧名 S01E02 每集标题`。集数优先用文件名解析出来的，
///   每集标题按集数从详情缓存里取；没查到详情就退回「剧名 S01E02」。
/// - 电影：`名称 (年份)`，年份优先用查到的，没有就用文件名里的。
///
/// 和 [normalUpdateBy] 一样整批写回，只动 newName，扩展名保持原样。
void tvUpdateNameBy(ProviderContainer container) {
  final List<TVGroup> groups = container.read(tvGroupsProvider);
  if (groups.isEmpty) return;

  final TvInfoGroups notifier = container.read(tvInfoGroupsProvider.notifier);
  final Map<String, String> names = <String, String>{};

  for (final TVGroup group in groups) {
    // 「其他视频」连片名都没解析出来，保持原样，别改成「其他视频 S00E01」。
    if (group.kind == TVKind.other) {
      for (final TVEpisode episode in group.episodes) {
        names[episode.file.id] = episode.file.name;
      }
      continue;
    }
    final TVInfoDetail? detail = notifier.detailOf(
      group.id,
      kind: group.kind,
      season: group.season,
    );
    for (int i = 0; i < group.episodes.length; i++) {
      final TVEpisode episode = group.episodes[i];
      final FileInfo file = episode.file;
      if (!file.checked) {
        names[file.id] = file.name;
        continue;
      }
      names[file.id] = sanitizeName(
        _tvName(group, detail, episode.episode ?? i + 1),
      );
    }
  }

  container.read(fileListProvider.notifier).updateRenamed(names: names);
}

String _tvName(TVGroup group, TVInfoDetail? detail, int episode) {
  final String title = detail?.title.isNotEmpty == true
      ? detail!.title
      : group.title;

  if (group.kind == TVKind.movie) {
    final int? year = detail?.year ?? group.year;
    return year == null ? title : '$title ($year)';
  }

  final int season = detail?.season ?? group.season;
  final String number =
      'S${season.toString().padLeft(2, '0')}E${episode.toString().padLeft(2, '0')}';
  final String? episodeTitle = detail?.episodes
      .where((TVEpisodeInfo e) => e.number == episode)
      .map((TVEpisodeInfo e) => e.title)
      .cast<String?>()
      .firstOrNull;
  final List<String> parts = <String>[
    title,
    number,
    if (episodeTitle != null && episodeTitle.isNotEmpty) episodeTitle,
  ];
  return parts.join(' ');
}
