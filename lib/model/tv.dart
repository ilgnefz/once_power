import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/enmu/tv.dart';
import 'package:once_power/src/rust/api/model.dart';

/// 从文件名里读出来的信息：属于哪个分组、是第几集。
@immutable
class VideoName {
  const VideoName({
    required this.kind,
    required this.title,
    this.season = 0,
    this.episode,
    this.year,
  });

  final TVKind kind;

  /// 作品名，分隔符已经换成空格。
  final String title;

  /// 第几季；电影和「其他视频」没有，记 0。
  final int season;

  /// 第几集；电影和「其他视频」没有。
  final int? episode;

  /// 上映年份，只有电影会填。
  final int? year;

  /// 这个文件该落进哪个分组，和 [TVGroup.id] 是同一套拼法。
  String get groupId => kind == TVKind.other
      ? TVGroup.otherId
      : TVGroup.idOf(kind, title, season);
}

/// 一组视频：一部剧的一季、一部番、一部电影，或者「其他视频」。
@immutable
class TVGroup {
  const TVGroup({
    required this.id,
    required this.title,
    required this.kind,
    this.season = 0,
    this.year,
    this.episodes = const <TVEpisode>[],
    this.customLabel,
  });

  /// 老数据里「其他视频」共用的固定 id；新分组会带父文件夹路径。
  static const String otherId = 'other';

  /// 「其他视频」按父文件夹分组：`other|<文件夹路径>`。
  static const String otherPrefix = 'other|';

  static String otherIdOf(String folder) => '$otherPrefix$folder';

  /// 从 other 分组 id 里取父文件夹名；路径分隔兼容 Windows / POSIX。
  static String otherTitleOf(String id) {
    if (id == otherId) return tr(AppL10n.tvOther);
    final String raw = id.startsWith(otherPrefix)
        ? id.substring(otherPrefix.length)
        : '';
    final List<String> parts = raw
        .split(RegExp(r'[\\/]'))
        .where((String part) => part.isNotEmpty)
        .toList();
    return parts.isEmpty ? tr(AppL10n.tvOther) : parts.last;
  }

  final String id;
  final String title;
  final TVKind kind;
  final int season;
  final int? year;
  final List<TVEpisode> episodes;

  /// 用户改过的完整显示名；非空时 [label] 直接用它，不再按类别拼季 / 年份。
  final String? customLabel;

  /// 分组 id 由「类别 + 标题 + 季」拼成：同一部剧的不同季就是两个分组。
  static String idOf(TVKind kind, String title, int season) =>
      '${kind.name}|$title|$season';

  /// 把 [idOf] 拼出来的 id 还原成分组。
  ///
  /// 用在「文件被拖进一个已经空了的组」——这时解析结果里已经没有那个分组，
  /// 只能靠 id 把标题拼回来，否则文件会无处安放。标题里带 `|` 也切得回来
  /// （第一个 `|` 之前是类别，最后一个之后是季，中间全都是标题）。
  static TVGroup? fromId(String id) {
    if (id == otherId || id.startsWith(otherPrefix)) {
      return TVGroup(id: id, title: otherTitleOf(id), kind: TVKind.other);
    }
    final int first = id.indexOf('|');
    final int last = id.lastIndexOf('|');
    if (first <= 0 || last <= first) return null;
    final TVKind? kind = TVKind.values.asNameMap()[id.substring(0, first)];
    final String title = id.substring(first + 1, last);
    final int season = int.tryParse(id.substring(last + 1)) ?? 0;
    if (kind == null || kind == TVKind.other || title.isEmpty) return null;
    return TVGroup(id: id, title: title, kind: kind, season: season);
  }

  /// 文件夹标题：用户改过就用自己的；否则剧集带上季，电影带上年份。
  String get label {
    final String custom = customLabel ?? '';
    if (custom.trim().isNotEmpty) return custom;
    return switch (kind) {
      TVKind.series =>
        season > 0
            ? '$title · ${tr(AppL10n.tvSeason, namedArgs: {'season': '$season'})}'
            : title,
      TVKind.movie => year == null ? title : '$title ($year)',
      TVKind.anime => title,
      // 解析不出片名时拿父文件夹名当标题，不再统称「其他视频」。
      TVKind.other => title.isEmpty ? tr(AppL10n.tvOther) : title,
    };
  }
}

/// 分组里的一个文件，带着它在这一组里的集数。
@immutable
class TVEpisode {
  const TVEpisode({required this.file, this.episode});

  final FileInfo file;

  /// 第几集；电影和「其他视频」为 null。
  final int? episode;
}
