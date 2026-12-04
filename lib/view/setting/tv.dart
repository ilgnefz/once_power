import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_dropdown/flutter_dropdown.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/enmu/tv_info.dart';
import 'package:once_power/service/storage.dart';
import 'package:once_power/widget/action/input.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:once_power/widget/base/text.dart';
import 'package:once_power/widget/setting/card.dart';
import 'package:once_power/widget/setting/click_text.dart';
import 'package:once_power/widget/setting/menu.dart';
import 'package:url_launcher/url_launcher.dart';

/// 设置 → 影视资料：来源、Key 和查询语言。
///
/// 现在只有 TMDB 一家，下拉框照样摆着 —— 以后加豆瓣 / IMDb 时，
/// [TVInfoSource] 里加一项、这里一行都不用改。
class TVKeyView extends StatefulWidget {
  const TVKeyView({super.key});

  @override
  State<TVKeyView> createState() => _TVKeyViewState();
}

class _TVKeyViewState extends State<TVKeyView> {
  late TVInfoSource _source = currentTVInfoSource();
  late String _language = currentTVInfoLanguage();

  /// 每家各自的 Key，一次读全，切下拉框不用再碰存储。
  late final Map<TVInfoSource, String> _keys = <TVInfoSource, String>{
    for (final TVInfoSource value in TVInfoSource.values)
      value: StorageService.getString(value.keyStorageKey) ?? '',
  };

  /// Key 默认遮起来：设置页经常被截屏、录屏。
  bool _obscure = true;

  /// 每敲一个字符写一次盘太浪费，停手再存。
  Timer? _saveTimer;
  Timer? _languageSaveTimer;

  String get _key => _keys[_source] ?? '';

  void _onChanged(String value) {
    setState(() => _keys[_source] = value);
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 400), _flush);
  }

  void _flush() {
    _saveTimer?.cancel();
    _saveTimer = null;
    unawaited(StorageService.setString(_source.keyStorageKey, _key.trim()));
  }

  @override
  void dispose() {
    // 改完立刻关掉设置页时，防抖还没到点，这里补存一次。
    _flush();
    _flushLanguage();
    super.dispose();
  }

  void _onSourceChanged(TVInfoSource value) {
    if (value == _source) return;
    // 先把上一家的改动存好，再换输入框里的那份 Key。
    _flush();
    setState(() => _source = value);
    unawaited(saveTVInfoSource(value));
  }

  void _onLanguageChanged(String value) {
    setState(() => _language = value);
    _languageSaveTimer?.cancel();
    _languageSaveTimer = Timer(
      const Duration(milliseconds: 400),
      _flushLanguage,
    );
  }

  void _flushLanguage() {
    _languageSaveTimer?.cancel();
    _languageSaveTimer = null;
    unawaited(saveTVInfoLanguage(_language));
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return SettingCard(
      title: context.tr(AppL10n.tvInfoTitle),
      spacing: 0.0,
      children: [
        SettingMenu<TVInfoSource>.dropdown(
          label: context.tr(AppL10n.tvInfoSource),
          value: _source,
          width: 148.0,
          items: TVInfoSource.values.map((TVInfoSource value) {
            return TextDropdownItem<TVInfoSource>(value, label: value.label);
          }).toList(),
          onChanged: _onSourceChanged,
        ),
        const SizedBox(height: AppNumber.spaceMedium),
        SettingMenu(
          label: context.tr(AppL10n.tvInfoKeyLabel),
          action: SizedBox(
            width: 320.0,
            child: EasyInput(
              value: _key,
              obscureText: _obscure,
              hintText: _source.keyHint,
              onChanged: _onChanged,
              suffix: ClickIcon(
                icon: _obscure
                    ? Icons.visibility_off_rounded
                    : Icons.visibility_rounded,
                iconSize: 16,
                size: 24,
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppNumber.spaceMedium),
        // OMDb 只返回英文，语言偏好对它无效：与其给个填了也不生效的框，
        // 不如直接说明。
        if (_source.supportsLanguage)
          SettingMenu(
            label: context.tr(AppL10n.tvInfoLanguage),
            action: SizedBox(
              width: 120.0,
              child: EasyInput(
                value: _language,
                hintText: context.tr(AppL10n.tvInfoLanguageHint),
                onChanged: _onLanguageChanged,
              ),
            ),
          )
        else
          BaseText(
            context.tr(AppL10n.tvLanguageUnsupported),
            maxLines: null,
            fontSize: 13,
            color: theme.hintColor,
          ),
        const SizedBox(height: AppNumber.spaceMedium),
        BaseText(
          context.tr(AppL10n.tvInfoDesc),
          maxLines: null,
          fontSize: 13,
          color: theme.hintColor,
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (_source.keyUrl != null)
              EasyClickText(
                label: context.tr(AppL10n.mapApply),
                onPressed: () =>
                    unawaited(launchUrl(Uri.parse(_source.keyUrl!))),
              ),
          ],
        ),
      ],
    );
  }
}
