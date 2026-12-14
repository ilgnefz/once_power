import 'dart:async';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_dropdown/flutter_dropdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/config/language.dart';
import 'package:once_power/constant/key.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/enmu/app.dart';
import 'package:once_power/provider/address.dart';
import 'package:once_power/provider/tv_info.dart';
import 'package:once_power/provider/value.dart';
import 'package:once_power/service/registry.dart';
import 'package:once_power/service/storage.dart';
import 'package:once_power/widget/action/number_input.dart';
import 'package:once_power/widget/base/dropdown.dart';
import 'package:once_power/widget/setting/card.dart';
import 'package:once_power/widget/setting/menu.dart';

class GeneralView extends ConsumerStatefulWidget {
  const GeneralView({super.key});

  @override
  ConsumerState<GeneralView> createState() => _GeneralViewState();
}

class _GeneralViewState extends ConsumerState<GeneralView> {
  /// 通用页的布尔开关：key 是落盘用的键，label 是 l10n 键，
  /// [windowsOnly] 的项只在 Windows 上显示。
  /// 新增开关只在这里加一行，读初值、渲染、落盘都由下面的循环统一处理。
  static const List<({String key, String label, bool windowsOnly})> _toggles = [
    (key: AppKeys.size, label: AppL10n.size, windowsOnly: false),
    (key: AppKeys.position, label: AppL10n.position, windowsOnly: false),
    (key: AppKeys.maximize, label: AppL10n.maximize, windowsOnly: false),
    // 注册表里的资源管理器菜单只有 Windows 有，其它平台不显示这个开关。
    (key: AppKeys.contextMenu, label: AppL10n.contextMenu, windowsOnly: true),
    (
      key: AppKeys.sendNotification,
      label: AppL10n.notification,
      windowsOnly: false,
    ),
  ];

  /// 当前平台是否显示这一项。
  static bool _visible(({String key, String label, bool windowsOnly}) item) =>
      !item.windowsOnly || Platform.isWindows;

  LanguageType language = .english;
  late final Map<String, bool> _values;

  @override
  void initState() {
    super.initState();
    // 与启动时 EasyLocalization.startLocale 用同一份配置，避免下拉选中项
    // 和界面实际语言不一致（没设置过时下拉跟随系统语言）。
    // 用 languageCode + countryCode 精确匹配：简体与繁体的 languageCode 都是
    // zh，只按 languageCode 会把繁体误选成简体。
    final Locale current = LanguageConfig.initialLocale;
    language = LanguageType.values.firstWhere(
      (LanguageType e) =>
          e.locale.languageCode == current.languageCode &&
          e.locale.countryCode == current.countryCode,
      orElse: () => LanguageType.english,
    );
    _values = {
      for (final item in _toggles)
        if (_visible(item)) item.key: StorageService.getBoolDefault(item.key),
    };
  }

  void _setBool(String key, bool value) {
    setState(() => _values[key] = value);
    unawaited(StorageService.setBool(key, value));
    // 右键菜单是系统级状态，光存开关没用：开着就写注册表，关掉就删干净。
    // 免安装版 exe 挪过位置也靠这里重写一次 command 里的绝对路径。
    if (key == AppKeys.contextMenu && Platform.isWindows) {
      if (value) {
        AppRegistry.register(title: context.tr(AppL10n.addToApp));
      } else {
        AppRegistry.unregister();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SettingCard(
      title: context.tr(AppL10n.general),
      children: [
        SettingMenu<LanguageType>.dropdown(
          label: context.tr(AppL10n.language),
          value: language,
          items: LanguageType.values.map((LanguageType value) {
            return TextDropdownItem<LanguageType>(value, label: value.label);
          }).toList(),
          onChanged: (LanguageType value) {
            setState(() => language = value);
            context.setLocale(value.locale);
            int index = LanguageType.values.indexOf(value);
            unawaited(StorageService.setInt(AppKeys.language, index));
            // 影视资料的语言偏好跟着界面语言走：中文界面查中文、英文界面查
            // 英文。写进 provider 而不是直接落盘，影视资料页的输入框才会跟着
            // 显示新值（设置弹窗里所有页是同时建好的，不会重新 initState）。
            ref
                .read(tvInfoLanguageProvider.notifier)
                .update(value.tvInfoLanguage);
            // 腾讯返回的地址会跟着界面语言变：换成新语言那一层缓存，否则
            // 列表里还是上一种语言的地址。
            ref
                .read(addressLookupProvider.notifier)
                .switchLanguage(value.locale.languageCode);
            // 右键菜单标题存在注册表里，换语言后要按新语言重写一遍；等这一帧
            // 重建完再取，tr 才是新语言。非 Windows 没有注册表菜单，跳过。
            if (Platform.isWindows) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                if (StorageService.getBoolDefault(AppKeys.contextMenu)) {
                  AppRegistry.register(title: context.tr(AppL10n.addToApp));
                }
              });
            }
          },
        ),
        for (final item in _toggles)
          if (_visible(item))
            SettingMenu.toggle(
              label: context.tr(item.label),
              value: _values[item.key]!,
              onChanged: (bool value) => _setBool(item.key, value),
            ),
        // 侧边菜单宽度：条件和值排一行（先条件，后值）。两个都放 provider 里
        // 而不是本页 state —— 改了面板立刻跟着变（设置弹窗盖在主页上，能直接
        // 看效果），关掉再打开也不会回到默认值。
        SettingMenu(
          label: context.tr(AppL10n.actionWidth),
          action: Row(
            spacing: AppNumber.spaceMedium,
            children: [
              EasyTextDropdown<ActionWidthMode>(
                value: ref.watch(actionPanelWidthModeProvider),
                width: 168.0,
                items: ActionWidthMode.values.map((ActionWidthMode value) {
                  return TextDropdownItem<ActionWidthMode>(
                    value,
                    label: value.label,
                  );
                }).toList(),
                onChanged: (ActionWidthMode value) => ref
                    .read(actionPanelWidthModeProvider.notifier)
                    .update(value),
              ),
              SizedBox(
                width: 116.0,
                child: NumberInput(
                  unit: 'px',
                  value: ref.watch(actionPanelWidthProvider),
                  min: AppNumber.actionWidthMin,
                  max: AppNumber.actionWidthMax,
                  onChanged: (int value) =>
                      ref.read(actionPanelWidthProvider.notifier).update(value),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
