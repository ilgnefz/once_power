import 'package:easy_localization/easy_localization.dart';
import 'package:once_power/config/language.dart';
import 'package:once_power/constant/key.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/text.dart';
import 'package:once_power/service/storage.dart';

/// 影视资料的来源。
///
/// 设置页的下拉框、各家 Key 的存档、查询实现都跟着枚举走——别在界面里写
/// `== tmdb` 的分支。加新来源时在这里加一项，并补一个对应的
/// `TVInfoBackend`（见 `network/tv.dart` 的 `backendOf`）。
enum TVInfoSource { tmdb, omdb }

extension TVInfoSourceExtension on TVInfoSource {
  String get label => switch (this) {
    TVInfoSource.tmdb => tr(AppL10n.tvSourceTmdb),
    // 品牌名不翻译。
    TVInfoSource.omdb => 'OMDb',
  };

  /// 这一家的 Key 存在哪个键下。每家一份，切下拉框时互不覆盖。
  String get keyStorageKey => switch (this) {
    TVInfoSource.tmdb => AppKeys.tmdbKey,
    TVInfoSource.omdb => AppKeys.omdbKey,
  };

  /// 「申请 Key」跳转的页面；没有就不显示那一行。
  String? get keyUrl => switch (this) {
    TVInfoSource.tmdb => AppText.tmdbKeyUrl,
    TVInfoSource.omdb => AppText.omdbKeyUrl,
  };

  /// 输入框的占位提示。
  String get keyHint => switch (this) {
    TVInfoSource.tmdb => tr(AppL10n.tvKeyHint),
    TVInfoSource.omdb => tr(AppL10n.tvKeyHintOmdb),
  };

  /// OMDb 只返回英文，语言偏好对它无效；缓存键也就不带语言。
  bool get supportsLanguage => switch (this) {
    TVInfoSource.tmdb => true,
    TVInfoSource.omdb => false,
  };
}

/// 查询资料时请求的语言（TMDB 的 `language` 参数）。
///
/// 和界面语言分开：界面是中文、想拿日文原名，在这里填 `ja-JP` 即可。不限制
/// 在几个选项里，TMDB 支持的 `语言-地区` 写法都能直接输入。每一条请求都必须
/// 带上它，否则 TMDB 一律按英文返回。
const String _tvInfoLanguageFallback = 'en-US';

/// 设置里的语言代码；没填过就跟着界面语言走：中文界面用简体，其余用英文。
String currentTVInfoLanguage() {
  final String stored = (StorageService.getString(AppKeys.tvLanguage) ?? '')
      .trim();
  if (stored.isNotEmpty) return stored;
  // 兼容旧版本按枚举下标存的值，别因为升级就丢掉用户选过的语言。
  final int? oldIndex = StorageService.getInt(AppKeys.tvLanguage);
  const List<String> legacyCodes = <String>[
    'zh-CN',
    'en-US',
    'zh-TW',
    'ja-JP',
    'ko-KR',
  ];
  if (oldIndex != null && oldIndex >= 0 && oldIndex < legacyCodes.length) {
    return legacyCodes[oldIndex];
  }
  return LanguageConfig.currentLanguageCode == 'zh'
      ? 'zh-CN'
      : _tvInfoLanguageFallback;
}

/// 空串等于没设置：删掉存档，下次查询退回按界面语言推断。
Future<void> saveTVInfoLanguage(String language) {
  final String value = language.trim();
  if (value.isEmpty) return StorageService.remove(AppKeys.tvLanguage);
  return StorageService.setString(AppKeys.tvLanguage, value);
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
