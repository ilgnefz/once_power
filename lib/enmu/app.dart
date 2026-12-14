import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/view/setting/appearance/appearance.dart';
import 'package:once_power/view/setting/general.dart';
import 'package:once_power/view/setting/log/log.dart';
import 'package:once_power/view/setting/map/map.dart';
import 'package:once_power/view/setting/other/other.dart';
import 'package:once_power/view/setting/rule.dart';
import 'package:once_power/view/setting/shortcut.dart';
import 'package:once_power/view/setting/tv.dart';

enum ThemeType { light, dark, system }

extension ThemeTypeExtension on ThemeType {
  ThemeMode get mode {
    switch (this) {
      case ThemeType.light:
        return ThemeMode.light;
      case ThemeType.dark:
        return ThemeMode.dark;
      case ThemeType.system:
        return ThemeMode.system;
    }
  }

  bool get isLight => this == ThemeType.light;
  bool get isDark => this == ThemeType.dark;
  bool get isSystem => this == ThemeType.system;
}

enum FunctionMode { replace, keep, advanced, organize }

/// 自定义侧边菜单宽度在什么时候生效。
///
/// - [always]：不管窗口多宽都用用户设的值；
/// - [wider]：只有窗口宽度超过 [AppNumber.actionWidthBreakpoint] 才用，窗口窄的
///   时候回落到默认宽度 —— 窗口本来就小，面板再占一大块，内容区就没了。
enum ActionWidthMode { always, wider }

extension ActionWidthModeExtension on ActionWidthMode {
  String get label {
    switch (this) {
      case ActionWidthMode.always:
        return tr(AppL10n.actionWidthAlways);
      case ActionWidthMode.wider:
        // 阈值放进文案里，用户不用去猜 N 是多少。
        return tr(
          AppL10n.actionWidthWider,
          namedArgs: <String, String>{
            'width': '${AppNumber.actionWidthBreakpoint.toInt()}',
          },
        );
    }
  }
}

extension FunctionModeExtension on FunctionMode {
  String get label {
    switch (this) {
      case FunctionMode.replace:
        return tr(AppL10n.replace);
      case FunctionMode.keep:
        return tr(AppL10n.keep);
      case FunctionMode.advanced:
        return tr(AppL10n.advanced);
      case FunctionMode.organize:
        return tr(AppL10n.organize);
    }
  }

  bool get isOrganize => this == FunctionMode.organize;
  bool get isKeep => this == FunctionMode.keep;
  bool get isAdvanced => this == FunctionMode.advanced;
  bool get isReplace => this == FunctionMode.replace;
}

enum LanguageType {
  english('English', 'en-US'),
  chinese('简体中文', 'zh-CN'),
  chineseTraditional('繁體中文', 'zh-TW'),
  japanese('日本語', 'ja-JP'),
  korean('한국어', 'ko-KR');

  final String label;

  /// 影视资料的语言偏好（TMDB 的 `language` 参数）。
  ///
  /// 切界面语言时把它一并写进设置（见 `view/setting/general/general.dart`）：中文界面
  /// 查中文资料、英文界面查英文资料，不用再去「影视资料」页填一次。之后想改
  /// 成别的语言（比如 `ja-JP`），在那一页手填即可。
  final String tvInfoLanguage;

  const LanguageType(this.label, this.tvInfoLanguage);
}

extension LanguageTypeExtension on LanguageType {
  Locale get locale {
    switch (this) {
      case LanguageType.english:
        return const Locale('en', 'US');
      case LanguageType.chinese:
        return const Locale('zh', 'CN');
      case LanguageType.chineseTraditional:
        return const Locale('zh', 'TW');
      case LanguageType.japanese:
        return const Locale('ja', 'JP');
      case LanguageType.korean:
        return const Locale('ko', 'KR');
    }
  }

  bool get isEnglish => this == LanguageType.english;
  bool get isChinese => this == LanguageType.chinese;
}

enum SettingType { rule, key, tvInfo, general, theme, log, shortcut, other }

extension SettingTypeExtension on SettingType {
  String get label {
    switch (this) {
      case SettingType.rule:
        return tr(AppL10n.rule);
      case SettingType.key:
        return tr(AppL10n.apiKey);
      case SettingType.tvInfo:
        return tr(AppL10n.tvInfoTitle);
      case SettingType.general:
        return tr(AppL10n.general);
      case SettingType.theme:
        return tr(AppL10n.appearance);
      case SettingType.log:
        return tr(AppL10n.log);
      case SettingType.shortcut:
        return tr(AppL10n.shortcut);
      case SettingType.other:
        return tr(AppL10n.other);
    }
  }

  Widget get view {
    switch (this) {
      case SettingType.rule:
        return const RuleView();
      case SettingType.key:
        return const MapKeyView();
      case SettingType.tvInfo:
        return const TVKeyView();
      case SettingType.general:
        return const GeneralView();
      case SettingType.theme:
        return const AppearanceView();
      case SettingType.log:
        return const LogView();
      case SettingType.shortcut:
        return const ShortcutView();
      case SettingType.other:
        return const OtherView();
    }
  }
}
