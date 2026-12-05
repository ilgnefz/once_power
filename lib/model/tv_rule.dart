import 'package:easy_localization/easy_localization.dart';
import 'package:once_power/constant/l10n.dart';

/// 命名规则要分开配的两套模板：剧集 / 番剧一套，电影一套。
///
/// 两套共用同一组变量；电影那边插了 `{season}` 这类季集变量，渲染出来是空
/// 字符串，会被 `renderTVTemplate` 顺手收拾掉，界面上那组标签也直接置灰。
enum TVRuleTarget { tv, movie }

/// 模板里变量的三个分组，界面上按这个顺序摆并各带一行小标题。
enum TVNameGroup { info, episode, file }

extension TVNameGroupLabel on TVNameGroup {
  String get label => switch (this) {
    TVNameGroup.info => tr(AppL10n.tvRuleGroupInfo),
    TVNameGroup.episode => tr(AppL10n.tvRuleGroupEpisode),
    TVNameGroup.file => tr(AppL10n.tvRuleGroupFile),
  };
}

/// 模板里能引用的变量，顺序即界面上标签的排列顺序。
///
/// [token] 是存进模板的占位符（`{title}`），必须保持 ASCII 且**不能改**——
/// 改了等于把用户已经存下的模板全部作废；界面上显示的是 [label]。
///
/// [glyph] 是输入框里的「一个字符」表示：输入框用私有区字符占位，再由
/// `TVTemplateController` 把它们画成小标签。变量在编辑框里因此只占一个字符，
/// 用户打不出来，也改不成 `{titl}` 这种半截的东西。
///
/// 季 [season]、集 [episode] 只表示「第几季 / 第几集」，**写法**（`1`、`S01`、
/// `第一季`、`I`）由设置 → 规则里的两个下拉决定（季见 `TVSeasonFormat`、集见
/// `TVNumberFormat`）：模板里插的是「季」「集」两个变量，输出长什么样跟着设置
/// 走，不用自己拼 `S{season}E{episode}`。
///
/// 宽 [width]、高 [height] 是视频自身的像素数（扫描时 exiftool 读进 `visual`），
/// 裸数字、不带档位：想要 `1080p` 就「高 + p」，想要 `1920x1080` 就中间夹个 `x`。
enum TVNameField {
  title('title', TVNameGroup.info),
  originalTitle('originalTitle', TVNameGroup.info),
  year('year', TVNameGroup.info),
  season('season', TVNameGroup.episode),
  episode('episode', TVNameGroup.episode),
  episodeTitle('episodeTitle', TVNameGroup.episode),
  fileName('fileName', TVNameGroup.file),
  width('width', TVNameGroup.file),
  height('height', TVNameGroup.file);

  const TVNameField(this.token, this.group);

  /// 存进模板的占位符正文（不含花括号）。
  final String token;

  final TVNameGroup group;

  /// 插进模板的那一段。
  String get placeholder => '{$token}';

  /// 输入框里的占位字符：私有使用区（U+E000 起），字体里没有字形，用户也
  /// 敲不出来，只作为「这里有一个变量」的标记存在。
  ///
  /// 按枚举下标取值，**顺序不可改**。
  String get glyph => String.fromCharCode(0xE000 + index);

  String get label => switch (this) {
    TVNameField.title => tr(AppL10n.tvRuleFieldTitle),
    TVNameField.originalTitle => tr(AppL10n.tvRuleFieldOriginalTitle),
    TVNameField.year => tr(AppL10n.tvRuleFieldYear),
    TVNameField.season => tr(AppL10n.tvRuleFieldSeason),
    TVNameField.episode => tr(AppL10n.tvRuleFieldEpisode),
    TVNameField.episodeTitle => tr(AppL10n.tvRuleFieldEpisodeTitle),
    TVNameField.fileName => tr(AppL10n.tvRuleFieldFileName),
    TVNameField.width => tr(AppL10n.tvRuleFieldWidth),
    TVNameField.height => tr(AppL10n.tvRuleFieldHeight),
  };

  /// 从输入框里的标记字符反查变量。
  static TVNameField? fromGlyph(String char) {
    for (final TVNameField field in values) {
      if (field.glyph == char) return field;
    }
    return null;
  }

  /// 从模板里的 `{title}` 反查变量。
  static TVNameField? fromToken(String token) {
    for (final TVNameField field in values) {
      if (field.token == token) return field;
    }
    return null;
  }
}
