import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/enmu/tv.dart';
import 'package:once_power/src/rust/api/model.dart';

/// 从文件名里读出来的信息：属于哪个分组、是第几集。
@immutable
class const VideoName({
  required final TVKind kind,

  /// 作品名，分隔符已经换成空格。
  required final String title,

  /// 第几季；电影和「其他视频」没有，记 0。
  final int season = 0,

  /// 第几集；电影和「其他视频」没有。
  final int? episode,

  /// 上映年份，只有电影会填。
  final int? year,
}) {
  /// 这个文件该落进哪个分组，和 [TVGroup.id] 是同一套拼法。
  String get groupId =>
      kind == .other ? TVGroup.otherId : TVGroup.idOf(kind, title, season);
}

/// 用户在编辑弹窗里填的统一季数写法：`剧名 S3`（S 不区分大小写）。
///
/// 为什么不用「剧名3」：那个 3 到底是剧名的一部分还是季数，谁也说不准。
/// `S3` 是语言无关的标记，解析出来后再由 [TVGroup.label] 按界面语言显示成
/// 「第 3 季」/「Season 3」。解析不出来就当普通自定义名字，原样显示。
final RegExp _tvNameRulePattern = RegExp(r'^(.*?)\s*[sS]\s*(\d{1,2})\s*$');

({String title, int season})? parseTVNameRule(String input) {
  final RegExpMatch? match = _tvNameRulePattern.firstMatch(input.trim());
  if (match == null) return null;
  final String title = match.group(1)!.trim();
  if (title.isEmpty) return null;
  return (title: title, season: int.parse(match.group(2)!));
}

/// 落盘前把 `剧名 s 3` 这类写法统一成 `剧名 S3`；没有季标记就保持原样。
String normalizeTVNameRule(String input) {
  final String trimmed = input.trim();
  final ({String title, int season})? parsed = parseTVNameRule(trimmed);
  return parsed == null ? trimmed : '${parsed.title} S${parsed.season}';
}

/// 编辑弹窗打开时输入框里的值：用户填过的规则优先，否则从现有分组拼一个。
String tvNameRuleOf(TVGroup group) {
  final String? rule = group.nameRule;
  if (rule != null && rule.trim().isNotEmpty) return rule;
  final String? custom = group.customLabel;
  if (custom != null && custom.trim().isNotEmpty) return custom;
  return group.season > 0 ? '${group.title} S${group.season}' : group.title;
}

/// 手工新建分组时，由「名字 + 类型」拼出分组 id。
///
/// 和解析出来的分组是同一套拼法（[TVGroup.idOf] / [TVGroup.otherIdOf]），
/// 所以新组建好后就能直接接文件、改类型、查资料。选了剧集 / 番剧时，名字里的
/// `剧名 S3` 按改名同一套规则拆成标题和季；选了「其他」则整串当标题，
/// `S3` 只是名字的一部分。名字为空返回 null。
String? newTVGroupId(String name, TVKind kind) {
  final String input = name.trim();
  if (input.isEmpty) return null;
  if (kind == TVKind.other) {
    // 「其他」的 id 带路径语义（`other|<文件夹>`），名字里的斜杠会被当成
    // 层级切掉，先换成空格。
    return TVGroup.otherIdOf(input.replaceAll(RegExp(r'[\\/]'), ' '));
  }
  final String rule = normalizeTVNameRule(input);
  final ({String title, int season})? parsed = parseTVNameRule(rule);
  return TVGroup.idOf(kind, parsed?.title ?? rule, parsed?.season ?? 0);
}

/// 一组视频：一部剧的一季、一部番、一部电影，或者「其他视频」。
@immutable
class const TVGroup({
  required final String id,
  required final String title,
  required final TVKind kind,
  final int season = 0,
  final int? year,
  final List<TVEpisode> episodes = const <TVEpisode>[],

  /// 用户改过的完整显示名（没有季标记时）；非空时 [label] 直接用它。
  final String? customLabel,

  /// 用户填的统一写法 `剧名 S3`。它由 [parseTVNameRule] 拆成标题和季数，
  /// 显示时仍走 [label] 的国际化拼法，不再把 `S3` 原样摆到界面上。
  final String? nameRule,
}) {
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
class const TVEpisode({
  required final FileInfo file,

  /// 第几集；电影和「其他视频」为 null。
  final int? episode,
});
