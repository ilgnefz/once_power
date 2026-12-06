import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/core/tv/tv_rule.dart';
import 'package:once_power/enmu/tv.dart';
import 'package:once_power/model/tv.dart';
import 'package:once_power/model/tv_info.dart';
import 'package:once_power/model/tv_rule.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/provider/tv.dart';
import 'package:once_power/provider/tv_info.dart';
import 'package:once_power/provider/tv_rule.dart';
import 'package:once_power/src/rust/api/model.dart';

import 'normal.dart' show sanitizeName;

void tvUpdateName(WidgetRef ref) =>
    tvUpdateNameBy(ProviderScope.containerOf(ref.context, listen: false));

/// 影视模式的新名字从「选中的影视资料 + 这一组的文件」算出来，按用户在
/// `TVRule` 页配的模板拼；两套模板默认都是 `{fileName}`，也就是默认等于
/// 原名、不动。
///
/// **模板用到的值还没获取到，新名字就留空**：片名 / 原名 / 年份 / 集标题得先
/// 联网查到资料才有，没获取时这些变量就是空。要是模板只写了 `{title}`，渲染
/// 出来是空字符串，这一条就是空名字 —— 不拿分组名（从文件名猜的）去凑，也不
/// 退回原名，预览列空着就是「还生成不了」。应用时 `rename.dart` 会跳过空名字，
/// 这些文件保持原名不动；等点了获取、资料到位，重算一次就补上了。
///
/// 只用得着文件名 / 宽高 / 季 / 集这些本地值的模板（比如默认的 `{fileName}`）
/// 不依赖资料，打开影视模式立刻就有名字。
///
/// 和 [normalUpdateBy] 一样整批写回，只动 newName，扩展名保持原样。
void tvUpdateNameBy(ProviderContainer container) {
  final List<TVGroup> groups = container.read(tvGroupsProvider);
  if (groups.isEmpty) return;

  final TvInfoGroups notifier = container.read(tvInfoGroupsProvider.notifier);
  final String tvTemplate = container.read(tvNameTemplateProvider);
  final String movieTemplate = container.read(movieNameTemplateProvider);
  // 季 / 集的写法（`1` / `S01` / `第一季` / `I`）是全局设置，两套模板共用。
  final TVSeasonFormat seasonFormat = container.read(seasonFormatProvider);
  final TVNumberFormat episodeFormat = container.read(episodeFormatProvider);
  final Map<String, String> names = <String, String>{};
  final Map<String, String> exts = <String, String>{};

  for (final TVGroup group in groups) {
    final bool isMovie = group.kind == TVKind.movie;
    final String template = tvTemplateOf(
      isMovie ? TVRuleTarget.movie : TVRuleTarget.tv,
      isMovie ? movieTemplate : tvTemplate,
    );
    // 手上有「选中的候选」才算查过资料。`current` 为空 = 还没点获取 / 一条没
    // 搜到 / 没填 Key，这时片名那类变量全是空。
    final TVInfo? info = group.kind == TVKind.other
        ? null
        : notifier.stateOf(group.id).current;
    final TVInfoDetail? detail = info == null
        ? null
        : notifier.detailOf(group.id, kind: group.kind, season: group.season);
    // 模板要的正是还没获取到的值：这一组先空着，别拼半成品。
    final bool waiting = info == null && tvTemplateNeedsInfo(template);
    for (int i = 0; i < group.episodes.length; i++) {
      final TVEpisode episode = group.episodes[i];
      final FileInfo file = episode.file;
      // 影视模式不管扩展名：普通模式（「修改后缀」开着）留下的 newExt 不该
      // 跟进这里，否则没参与改名的文件也会被顺手改后缀。
      exts[file.id] = file.ext;
      // 没勾选 = 不参与重命名，名字保持原样。
      if (!file.checked) {
        names[file.id] = file.name;
        continue;
      }
      if (waiting) {
        names[file.id] = '';
        continue;
      }
      names[file.id] = sanitizeName(
        _tvName(
          group,
          info,
          detail,
          episode.episode ?? i + 1,
          file,
          template: template,
          isMovie: isMovie,
          seasonFormat: seasonFormat,
          episodeFormat: episodeFormat,
        ),
      );
    }
  }

  container
      .read(fileListProvider.notifier)
      .updateRenamed(names: names, exts: exts);
}

String _tvName(
  TVGroup group,
  TVInfo? info,
  TVInfoDetail? detail,
  int episode,
  FileInfo file, {
  required String template,
  required bool isMovie,
  required TVSeasonFormat seasonFormat,
  required TVNumberFormat episodeFormat,
}) {
  // 详情没查到（请求失败 / 这个来源不给季集）时退回候选项里的片名。
  // 分组名是从文件名里猜的，不拿来当片名 —— 猜错了就是把文件改成别的片子。
  final String title = detail?.title.isNotEmpty == true
      ? detail!.title
      : (info?.title ?? '');

  final Map<TVNameField, String> values = <TVNameField, String>{
    TVNameField.title: title,
    TVNameField.originalTitle:
        detail?.originalTitle ?? info?.originalTitle ?? '',
    TVNameField.year:
        (detail?.year ?? info?.year ?? group.year)?.toString() ?? '',
    TVNameField.fileName: file.name,
    // 宽高是视频自身的像素（扫描时 exiftool 已经读进 `visual`），不按文件名里
    // 写的 `1080p` 猜：名字里没写也一样有值，写了 `4K` 也不会被当成 3840。
    // 没读到（0）就留空，别把 0 拼进名字里。
    TVNameField.width: _pixel(file.visual?.width ?? 0),
    TVNameField.height: _pixel(file.visual?.height ?? 0),
  };

  if (!isMovie) {
    // 详情里的季才是真拿到集名的那个季（某季不存在时后端会退到第 1 季）。
    // 旧缓存可能记着 0，兜一下别写出「S00E01」。
    final int season = (detail?.season ?? 0) > 0
        ? detail!.season
        : (group.season > 0 ? group.season : 1);
    final String? episodeTitle = detail?.episodes
        .where((TVEpisodeInfo e) => e.number == episode)
        .map((TVEpisodeInfo e) => e.title)
        .cast<String?>()
        .firstOrNull;
    values
      // 季 / 集只给数字，写法按设置里的下拉拼（`1` / `S01` / `第一季` / `I`）。
      ..[TVNameField.season] = tvSeasonText(seasonFormat, season)
      ..[TVNameField.episode] = tvNumberText(
        episodeFormat,
        episode,
        prefix: 'E',
        unit: '集',
      )
      ..[TVNameField.episodeTitle] = episodeTitle ?? '';
  }

  // 渲染完只剩分隔符（模板里的变量全空）时，这里就是空字符串：空名字交给
  // `rename.dart` 跳过，别退回右上角那个猜出来的组名。
  return renderTVTemplate(template, values);
}

/// 宽 / 高一类的裸数字：0 表示没读到，当空值，别把 `0` 写进文件名。
String _pixel(int value) => value > 0 ? '$value' : '';
