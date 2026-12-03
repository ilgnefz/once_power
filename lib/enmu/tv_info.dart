import 'package:easy_localization/easy_localization.dart';
import 'package:once_power/config/language.dart';
import 'package:once_power/constant/key.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/text.dart';
import 'package:once_power/service/storage.dart';

/// 影视资料的来源。
///
/// 现在只有 TMDB。以后要加豆瓣 / IMDb，在这里加一项，设置页的下拉框、
/// 各家 Key 的存档、查询实现都跟着枚举走——别在界面里写 `== tmdb` 的分支。
enum TVInfoSource { tmdb }

extension TVInfoSourceExtension on TVInfoSource {
  String get label => switch (this) {
    TVInfoSource.tmdb => tr(AppL10n.tvSourceTmdb),
  };

  /// 这一家的 Key 存在哪个键下。每家一份，切下拉框时互不覆盖。
  String get keyStorageKey => switch (this) {
    TVInfoSource.tmdb => AppKeys.tmdbKey,
  };

  /// 「申请 Key」跳转的页面；没有就不显示那一行。
  String? get keyUrl => switch (this) {
    TVInfoSource.tmdb => AppText.tmdbKeyUrl,
  };

  /// 输入框的占位提示。
  String get keyHint => switch (this) {
    TVInfoSource.tmdb => tr(AppL10n.tvKeyHint),
  };
}

/// 查询资料时请求的语言（TMDB 的 `language` 参数）。
///
/// 和界面语言分开：界面是中文、想拿日文原名，在这里选日本語即可。每一条
/// 请求都必须带上它，否则 TMDB 一律按英文返回。
enum TVInfoLanguage { zhCN, enUS, zhTW, jaJP, koKR }

extension TVInfoLanguageExtension on TVInfoLanguage {
  /// TMDB 的取值写法：`zh-CN` / `en-US` / ...
  String get code => switch (this) {
    TVInfoLanguage.zhCN => 'zh-CN',
    TVInfoLanguage.enUS => 'en-US',
    TVInfoLanguage.zhTW => 'zh-TW',
    TVInfoLanguage.jaJP => 'ja-JP',
    TVInfoLanguage.koKR => 'ko-KR',
  };

  /// 用语言自己的写法，切换时不用先认字。
  String get label => switch (this) {
    TVInfoLanguage.zhCN => '简体中文',
    TVInfoLanguage.enUS => 'English',
    TVInfoLanguage.zhTW => '繁體中文',
    TVInfoLanguage.jaJP => '日本語',
    TVInfoLanguage.koKR => '한국어',
  };

  /// 没设置过时跟着界面语言走：中文界面用简体，其余用英文。
  static TVInfoLanguage forLanguageCode(String code) =>
      code == 'zh' ? TVInfoLanguage.zhCN : TVInfoLanguage.enUS;
}

/// 设置里选的资料来源。
TVInfoSource currentTVInfoSource() =>
    StorageService.getEnum(AppKeys.tvInfoSource, TVInfoSource.values);

Future<void> saveTVInfoSource(TVInfoSource source) =>
    StorageService.setEnum(AppKeys.tvInfoSource, TVInfoSource.values, source);

/// 某一家的 Key；没填或只有空白返回 null。
String? tvInfoKey([TVInfoSource? source]) {
  final TVInfoSource target = source ?? currentTVInfoSource();
  final String value = (StorageService.getString(target.keyStorageKey) ?? '')
      .trim();
  return value.isEmpty ? null : value;
}

/// 设置里的语言偏好；没选过就跟界面语言走。
TVInfoLanguage currentTVInfoLanguage() {
  final TVInfoLanguage system = TVInfoLanguageExtension.forLanguageCode(
    LanguageConfig.currentLanguageCode,
  );
  return StorageService.getEnum(
    AppKeys.tvLanguage,
    TVInfoLanguage.values,
    fallback: system,
  );
}

Future<void> saveTVInfoLanguage(TVInfoLanguage language) =>
    StorageService.setEnum(AppKeys.tvLanguage, TVInfoLanguage.values, language);
