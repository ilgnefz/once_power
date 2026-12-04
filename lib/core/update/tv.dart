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
/// **没拿到资料就不改名**：分组名是从文件名猜出来的（`_` `.` 换成空格、
/// 截掉季集号），还没点获取时拿它当新名，等于用户只是把视频拖进来看一眼分组，
/// 文件就被悄悄改了名。所以只有这一组已经有选中的候选时才生成新名，其余一律
/// 保留原名；没勾选的文件同理（勾选 = 参与重命名）。
///
/// 和 [normalUpdateBy] 一样整批写回，只动 newName，扩展名保持原样。
void tvUpdateNameBy(ProviderContainer container) {
  final List<TVGroup> groups = container.read(tvGroupsProvider);
  if (groups.isEmpty) return;

  final TvInfoGroups notifier = container.read(tvInfoGroupsProvider.notifier);
  final Map<String, String> names = <String, String>{};
  final Map<String, String> exts = <String, String>{};

  for (final TVGroup group in groups) {
    // 手上有「选中的候选」才算查过资料。`current` 为空 = 还没点获取 / 一条没
    // 搜到 / 没填 Key，这时不知道正确片名，别拿猜出来的组名去改名。
    final TVInfo? info = group.kind == TVKind.other
        ? null
        : notifier.stateOf(group.id).current;
    final TVInfoDetail? detail = info == null
        ? null
        : notifier.detailOf(group.id, kind: group.kind, season: group.season);
    for (int i = 0; i < group.episodes.length; i++) {
      final TVEpisode episode = group.episodes[i];
      final FileInfo file = episode.file;
      // 影视模式不管扩展名：普通模式（「修改后缀」开着）留下的 newExt 不该
      // 跟进这里，否则没参与改名的文件也会被顺手改后缀。
      exts[file.id] = file.ext;
      if (!file.checked || info == null) {
        names[file.id] = file.name;
        continue;
      }
      names[file.id] = sanitizeName(
        _tvName(group, info, detail, episode.episode ?? i + 1),
      );
    }
  }

  container
      .read(fileListProvider.notifier)
      .updateRenamed(names: names, exts: exts);
}

String _tvName(TVGroup group, TVInfo info, TVInfoDetail? detail, int episode) {
  // 详情没查到（请求失败 / 这个来源不给季集）时退回候选里的片名，最后才是
  // 分组名 —— 分组名是猜的，尽量不用。
  final String title = detail?.title.isNotEmpty == true
      ? detail!.title
      : info.title.isNotEmpty
      ? info.title
      : group.title;

  if (group.kind == TVKind.movie) {
    final int? year = detail?.year ?? info.year ?? group.year;
    return year == null ? title : '$title ($year)';
  }

  // 详情里的季才是真拿到集名的那个季（某季不存在时后端会退到第 1 季）。
  // 旧缓存可能记着 0，兜一下别写出「S00E01」。
  final int season = (detail?.season ?? 0) > 0
      ? detail!.season
      : (group.season > 0 ? group.season : 1);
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
