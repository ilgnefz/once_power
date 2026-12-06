import 'package:easy_localization/easy_localization.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/enmu/tv.dart';
import 'package:once_power/model/tv.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:path/path.dart' as p;

/// 剧集：`S01E02`、`S1.E2`、`s01_e02`，前后都允许有分隔符。
final RegExp seriesPattern = RegExp(
  r'(?:^|[._\s-])[Ss](\d{1,2})[.\s_-]*[Ee](\d{1,2})\b',
);

/// 番剧：`[字幕组] 番名 [01][1080p]`；方括号中英文都认（`【】` 也常见）。
final RegExp animePattern = RegExp(
  r'^[\[【][^\[\]【】]+[\]】]\s*(?:[\[【]([^\[\]【】]+)[\]】]|(.+?))\s*[\[【]',
);

/// 电影：`片名.2024.1080p.WEB-DL.x264-GROUP`。
///
/// 只认「片名 + 年代」这个骨架，后面的分辨率 / 来源 / 编码 / 版本 / 发布组
/// 全是可选的 —— 少了哪一段都不该整条认不出来。
final RegExp moviePattern = RegExp(
  r'^'
  r'(.+?)' // 1 片名
  r'[._\s]'
  r'(19\d{2}|20\d{2})' // 2 年份
  r'(?:[._\s](\d{3,4}p))?' // 3 分辨率
  r'(?:[._\s](HQ|HQREMUX|HYBRID|REMASTERED))?' // 4 质量修饰
  r'(?:[._\s](WEB[-.]DL|BluRay|Blu[-.]Ray|REMUX|WEBRip|BRRip|DVDRip'
  r'|HDRip|CAM|TS|HDTV|PDTV|SATRip))?' // 5 来源
  r'(?:[._\s](H\.?265|HEVC|x265|H\.?264|x264|AVC|AV1|VP9))?' // 6 编码
  r'(?:[._\s]([A-Za-z0-9.+\-]+?))?' // 7 音频
  r'(?:[._\s]((?:PROPER|REPACK|EXTENDED|DC|IMAX|HDR|SDR|DV|3D|REMUX'
  r'|COMPLETE|INTERNAL|READNFO)[._\s]*(?:PROPER|REPACK|EXTENDED|DC|IMAX'
  r'|HDR|SDR|DV|3D|REMUX|COMPLETE|INTERNAL|READNFO)*))?' // 8 版本
  r'(?:[._\s-]([A-Za-z0-9]+))?' // 9 发布组
  r'(?:\.\w{2,4})?$',
  caseSensitive: false,
);

/// 番剧集数，按优先级依次试：`[01]` / `【01】`、`第01集`、`Vol.1`、` 01.`。
///
/// 第一个是关键：`[1080p]` 这种方块里的分辨率因为后面跟的不是 `]`，不会被当成集数。
final List<RegExp> animeEpisodePatterns = <RegExp>[
  RegExp(r'[\[【](\d{1,3})[\]】]'),
  RegExp(r'第\s*(\d{1,3})\s*[集话話]'),
  RegExp(r'[Vv]ol\.?\s*(\d{1,3})'),
  RegExp(r'[\s._-](\d{1,3})(?:[.\s]|$)'),
];

/// 解析结果的缓存。列表每变一次（勾选、改名）都要重新分组，同一个名字不该
/// 反复跑三条正则；名字是有限的，缓存到一定量清空一次即可。
final Map<String, VideoName> _nameCache = <String, VideoName>{};

/// 从文件名读出分组归属与集数，读不出来的归「其他视频」。
VideoName parseVideoName(String name) {
  final VideoName? cached = _nameCache[name];
  if (cached != null) return cached;
  final VideoName parsed = _parseVideoName(name.trim());
  if (_nameCache.length >= 4096) _nameCache.clear();
  _nameCache[name] = parsed;
  return parsed;
}

VideoName _parseVideoName(String name) {
  // 顺序不能换：`S01E02` 一定不是电影，番剧的方括号开头的也不会是电影。
  // 反过来，电影名里带「S1E1」这种几乎不可能，先认剧集最稳。
  final RegExpMatch? series = seriesPattern.firstMatch(name);
  if (series != null) {
    final String title = _cleanTitle(name.substring(0, series.start));
    if (title.isNotEmpty) {
      return VideoName(
        kind: TVKind.series,
        title: title,
        season: int.parse(series.group(1)!),
        episode: int.parse(series.group(2)!),
      );
    }
  }
  final RegExpMatch? anime = animePattern.firstMatch(name);
  if (anime != null) {
    final String title = _cleanTitle(anime.group(1) ?? anime.group(2) ?? '');
    if (title.isNotEmpty) {
      return VideoName(
        kind: TVKind.anime,
        title: title,
        season: 1,
        episode: _animeEpisode(name),
      );
    }
  }
  final RegExpMatch? movie = moviePattern.firstMatch(name);
  if (movie != null) {
    final String title = _cleanTitle(movie.group(1) ?? '');
    if (title.isNotEmpty) {
      return VideoName(
        kind: TVKind.movie,
        title: title,
        year: int.tryParse(movie.group(2)!),
      );
    }
  }
  return VideoName(kind: TVKind.other, title: tr(AppL10n.tvOther));
}

/// 片名清洗：分隔符换成空格，连续空白压成一个，去掉首尾。
String _cleanTitle(String value) => value
    .replaceAll(RegExp(r'[._\-]'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

int? _animeEpisode(String name) {
  for (final RegExp pattern in animeEpisodePatterns) {
    final int? value = int.tryParse(pattern.firstMatch(name)?.group(1) ?? '');
    if (value != null) return value;
  }
  return null;
}

/// 把文件列表按解析结果分组。
///
/// - 分组顺序：用户在影视视图里拖过就按 [order]，没拖过的按「第一次出现的
///   先后」接在后面；「其他视频」没被特意排过就放最后（它不是作品，只是没
///   认出来的那一堆）。
/// - 组内顺序：文件在 [files] 里的先后，不另行排序 —— 列表本来就按用户选的
///   方式排好了，再排一次反而会跟拖动结果打架。
/// - 被用户拖到别的组的文件（[moved]）听用户的，解析结果只用来取集数。
/// - 被清空的分组默认随文件一起消失；但它在 [kept] 里就保留一个空文件夹
///   （标题、类别、季从 id 还原），等以后再加文件或手动建自定义分组。
/// - 用户改过的分组名（[renamed]）盖在解析出的标题上；只改显示，不改解析。
/// - 用户手动指定过的类型（[kinds]）盖在解析出的 [TVKind] 上，「其他视频」
///   也能被改成剧集 / 电影去查资料。
/// - 解析不出来的视频按父文件夹分组，标题直接用文件夹名。
List<TVGroup> buildTVGroups(
  List<FileInfo> files, {
  List<String> order = const <String>[],
  Map<String, String> moved = const <String, String>{},
  List<String> kept = const <String>[],
  Map<String, String> renamed = const <String, String>{},
  Map<String, TVKind> kinds = const <String, TVKind>{},
}) {
  final Map<String, TVGroup> meta = <String, TVGroup>{};
  final Map<String, List<TVEpisode>> members = <String, List<TVEpisode>>{};
  for (final FileInfo file in files) {
    if (file.fileType != FileType.video) continue;
    final VideoName parsed = parseVideoName(file.name);
    // 认不出片名的，按父文件夹归组；别把所有这类文件塞进同一个「其他视频」。
    final String defaultId = parsed.kind == TVKind.other
        ? TVGroup.otherIdOf(file.folder)
        : parsed.groupId;
    final String id = moved[file.id] ?? defaultId;
    // 分组元信息优先用解析结果；被挪到别的组时标题只能从 id 还原。
    meta.putIfAbsent(id, () {
      if (id != defaultId) return TVGroup.fromId(id) ?? _groupOf(parsed);
      if (parsed.kind != TVKind.other) return _groupOf(parsed);
      final String folder = p.basename(file.folder);
      return TVGroup(
        id: id,
        title: folder.isEmpty || folder == '.' ? tr(AppL10n.tvOther) : folder,
        kind: TVKind.other,
      );
    });
    members
        .putIfAbsent(id, () => <TVEpisode>[])
        .add(TVEpisode(file: file, episode: parsed.episode));
  }

  // 清空后保留的分组：补一个没有文件的空组，标题 / 类别从 id 还原。
  for (final String id in kept) {
    if (members.containsKey(id)) continue;
    final TVGroup? group = TVGroup.fromId(id);
    if (group == null) continue;
    meta.putIfAbsent(id, () => group);
    members.putIfAbsent(id, () => <TVEpisode>[]);
  }

  if (members.isEmpty) return const <TVGroup>[];
  return <TVGroup>[
    for (final String id in _groupOrder(members.keys.toList(), meta, order))
      _applyNameRule(
        TVGroup(
          id: id,
          title: meta[id]!.title,
          kind: kinds[id] ?? meta[id]!.kind,
          season: meta[id]!.season,
          year: meta[id]!.year,
          episodes: List<TVEpisode>.unmodifiable(members[id]!),
        ),
        renamed[id],
      ),
  ];
}

/// 把用户在编辑弹窗里填的统一写法 `剧名 S3` 拆进标题和季数：
/// 搜索用干净的剧名，详情按 S 后面的季数取，显示仍交回 [TVGroup.label]
/// 按界面语言拼成「第 3 季」。没写季标记的名字维持原来的自定义显示行为。
TVGroup _applyNameRule(TVGroup group, String? rule) {
  final String? value = rule?.trim();
  if (value == null || value.isEmpty) return group;
  final ({String title, int season})? parsed = parseTVNameRule(value);
  if (parsed == null) {
    return TVGroup(
      id: group.id,
      title: group.title,
      kind: group.kind,
      season: group.season,
      year: group.year,
      episodes: group.episodes,
      customLabel: value,
    );
  }
  return TVGroup(
    id: group.id,
    title: parsed.title,
    kind: group.kind,
    season: parsed.season,
    year: group.year,
    episodes: group.episodes,
    nameRule: value,
  );
}

/// 解析结果本身的元信息，只在没有别的来源时兜底用。
TVGroup _groupOf(VideoName parsed) => TVGroup(
  id: parsed.groupId,
  title: parsed.title,
  kind: parsed.kind,
  season: parsed.season,
  year: parsed.year,
);

/// 分组 id 的最终顺序：用户排过的在前（按用户顺序），新出现的接在后面。
List<String> _groupOrder(
  List<String> ids,
  Map<String, TVGroup> meta,
  List<String> order,
) {
  final List<String> next = <String>[
    for (final String id in order)
      if (meta.containsKey(id)) id,
    for (final String id in ids)
      if (!order.contains(id)) id,
  ];
  // 解析不出来的组默认沉底；用户亲手拖过它们就不再动。
  bool isOther(String id) =>
      id == TVGroup.otherId || id.startsWith(TVGroup.otherPrefix);
  if (!order.any(isOther)) {
    final List<String> others = next.where(isOther).toList();
    next.removeWhere(isOther);
    next.addAll(others);
  }
  return next;
}
