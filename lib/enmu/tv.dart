import 'package:easy_localization/easy_localization.dart';
import 'package:once_power/constant/icon.dart';
import 'package:once_power/constant/l10n.dart';

/// 影视面板的两个页签：左边挑组，右边配规则。
///
/// 放在这里是为了让页签本身带翻译 —— 原来 [TVTab] 里写死的是中文，切到英文
/// 界面仍旧显示「列表 / 规则」。
enum TVTabType { list, rule }

extension TVTabTypeLabel on TVTabType {
  String get label => switch (this) {
    TVTabType.list => tr(AppL10n.tvTabList),
    TVTabType.rule => tr(AppL10n.tvTabRule),
  };
}

/// 影视文件的分组类别。
enum TVKind {
  /// 剧集：`S01E02` 这种。
  series,

  /// 番剧：`[字幕组] 番名 [01]` 这种。
  anime,

  /// 电影：`片名.2024.1080p` 这种。
  movie,

  /// 认不出来的，全归到这一组。
  other,
}

extension TVKindLabel on TVKind {
  String get label => switch (this) {
    TVKind.series => tr(AppL10n.tvKindSeries),
    TVKind.anime => tr(AppL10n.tvKindAnime),
    TVKind.movie => tr(AppL10n.tvKindMovie),
    TVKind.other => tr(AppL10n.tvKindOther),
  };
}

extension TVKindIcon on TVKind {
  /// 分组图标：一眼分出这是剧、番、电影还是没认出来的。
  String get icon => switch (this) {
    TVKind.series => AppIcons.tv,
    TVKind.anime => AppIcons.tv,
    TVKind.movie => AppIcons.movie,
    TVKind.other => AppIcons.videoFile,
  };
}

/// 去 TMDB 查资料时走哪个接口。
///
/// 只分两条路：剧集 / 番剧查 `/search/tv` + `/tv/{id}/season/{n}`，电影查
/// `/search/movie`。所以不需要给 [TVKind] 再加一套枚举 —— 直接映射过去即可，
/// `other` 连片名都没认出来，投 null 表示不查。
enum TmdbMedia { tv, movie }

extension TVKindTmdb on TVKind {
  /// 这一类该查哪个接口；`other` 为 null（不进查询队列）。
  TmdbMedia? get tmdbMedia => switch (this) {
    TVKind.series || TVKind.anime => TmdbMedia.tv,
    TVKind.movie => TmdbMedia.movie,
    TVKind.other => null,
  };
}

/// 季 / 集在文件名里的写法，设置 → 规则里两个下拉分别选。
///
/// 这是**集**能选的三档，也是季的前三档；季多一档罗马数字，见
/// [TVSeasonFormat]。集不单列罗马数字 —— 没有「第 IV 集」这种写法习惯。
///
/// 存的是枚举下标（`StorageService.getEnum`），**顺序不可改**：改了等于把用户
/// 已经存下的偏好悄悄换成另一项。
enum TVNumberFormat {
  /// 裸数字：`1`、`2`。
  plain,

  /// 前缀 + 两位补零：`S01`、`E01`（三位数不截断，`S100` 照写）。
  padded,

  /// 中文序数：`第一季`、`第一集`（只影响输出，跟界面语言无关）。
  ordinal,
}

/// 季在文件名里的写法：在 [TVNumberFormat] 的基础上多一档罗马数字。
///
/// 前三个下标和 [TVNumberFormat] 一一对应，所以已经存下的「裸数字 / 补零 /
/// 中文序数」不用迁移；顺序同样不可改。
enum TVSeasonFormat {
  plain,
  padded,
  ordinal,

  /// 罗马数字：`I`、`II`、`IV`（即 `1`、`2`、`4`）。
  roman,
}

extension TVSeasonFormatBase on TVSeasonFormat {
  /// 换成 [TVNumberFormat] 里对应的一档；罗马数字没有对应项（自己拼）。
  TVNumberFormat? get base => switch (this) {
    TVSeasonFormat.plain => TVNumberFormat.plain,
    TVSeasonFormat.padded => TVNumberFormat.padded,
    TVSeasonFormat.ordinal => TVNumberFormat.ordinal,
    TVSeasonFormat.roman => null,
  };
}

extension TVNumberFormatExample on TVNumberFormat {
  /// 下拉框里拿例子当选项文案：`1` / `S01` / `第一季`。
  ///
  /// 例子**不翻译**——它最终会写进文件名，跟着界面语言变反而是错的。
  String example({required String prefix, required String unit}) =>
      switch (this) {
        TVNumberFormat.plain => '1',
        TVNumberFormat.padded => '${prefix}01',
        TVNumberFormat.ordinal => '第一$unit',
      };
}

extension TVSeasonFormatExample on TVSeasonFormat {
  /// 季下拉的选项文案：`1` / `S01` / `第一季` / `I`。
  ///
  /// 前三个和集共用同一套例子（只是量词不同），罗马数字单独给一个。
  String get example => switch (this) {
    TVSeasonFormat.roman => 'I',
    _ => base!.example(prefix: 'S', unit: '季'),
  };
}
