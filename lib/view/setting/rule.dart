import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_dropdown/flutter_dropdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/key.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/thumbnail.dart';
import 'package:once_power/enmu/date.dart';
import 'package:once_power/enmu/tv.dart';
import 'package:once_power/provider/switch.dart';
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/provider/tv_rule.dart';
import 'package:once_power/service/storage.dart';
import 'package:once_power/widget/action/input.dart';
import 'package:once_power/widget/action/number_input.dart';
import 'package:once_power/widget/base/dropdown.dart';
import 'package:once_power/widget/base/text.dart';
import 'package:once_power/widget/setting/card.dart';
import 'package:once_power/widget/setting/menu.dart';

class RuleView extends ConsumerStatefulWidget {
  const RuleView({super.key});

  @override
  ConsumerState<RuleView> createState() => _RuleViewState();
}

class _RuleViewState extends ConsumerState<RuleView> {
  late RuleDate ruleDate;
  late RuleDateSeparator ruleDateSeparator;
  late int renameNum;
  late String renamePrefix, renameSuffix;

  /// 视频封面截取到第几秒。
  late int thumbnailTime;

  /// 改封面时间时的防抖：输入框每敲一位都会回调，停手再重算。
  Timer? _thumbnailTimer;

  /// 「用时读一次」就够的开关：只落盘，不通知别处。
  /// swapLabel 不放这里——它要驱动 action 区，状态统一由 isSwapLabelProvider 持有。
  static const List<String> _storageKeys = [
    AppKeys.addSelf,
    AppKeys.addFirst,
    AppKeys.keepLnk,
    AppKeys.cancelRename,
    AppKeys.autoRename,
  ];

  late final Map<String, bool> _values;

  @override
  void initState() {
    super.initState();
    ruleDate = StorageService.getEnum(AppKeys.ruleDate, RuleDate.values);
    ruleDateSeparator = StorageService.getEnum(
      AppKeys.ruleDateSeparator,
      RuleDateSeparator.values,
    );
    renameNum = StorageService.getInt(AppKeys.autoRenameNum) ?? 0;
    renamePrefix = StorageService.getString(AppKeys.autoRenamePrefix) ?? '_';
    renameSuffix = StorageService.getString(AppKeys.autoRenameSuffix) ?? '';
    thumbnailTime = thumbnailSecond();
    _values = {
      for (final String key in _storageKeys)
        key: StorageService.getBoolDefault(key),
    };
  }

  void _setBool(String key, bool value) {
    setState(() => _values[key] = value);
    unawaited(StorageService.setBool(key, value));
  }

  /// 改封面截取时间：落盘 + 让已有视频按新时间重出一遍封面。
  ///
  /// 防抖一下再重算 —— 1 → 12 → 120 每一击都触发的话，前两批生成刚起
  /// 就被下一批顶掉，白解码。
  void _setThumbnailTime(int value) {
    if (value == thumbnailTime) return;
    setState(() => thumbnailTime = value);
    unawaited(StorageService.setInt(AppKeys.thumbnailTime, value));
    _thumbnailTimer?.cancel();
    _thumbnailTimer = Timer(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      unawaited(regenerateThumbnails(ProviderScope.containerOf(context)));
    });
  }

  @override
  void dispose() {
    _thumbnailTimer?.cancel();
    super.dispose();
  }

  /// 本地 state + Storage 的开关，摆放顺序由 build 里的调用顺序决定。
  Widget _storageToggle(String key, String label) => SettingMenu.toggle(
    label: context.tr(label),
    value: _values[key]!,
    onChanged: (bool value) => _setBool(key, value),
  );

  /// Riverpod 开关：值由外部 watch 传入，切换交给对应 notifier。
  Widget _providerToggle(String label, bool value, void Function() onToggle) =>
      SettingMenu.toggle(
        label: context.tr(label),
        value: value,
        onChanged: (_) => onToggle(),
      );

  /// 存枚举下标的下拉：读写都走 StorageService，读回来时越界会退回第一项。
  Widget _enumDropdown<T extends Enum>({
    required String storageKey,
    required List<T> values,
    required T value,
    required double width,
    required String Function(T) labelOf,
    required void Function(T) onSelected,
  }) => EasyTextDropdown<T>(
    width: width,
    value: value,
    items: <TextDropdownItem<T>>[
      for (final T item in values)
        TextDropdownItem<T>(item, label: labelOf(item)),
    ],
    onChanged: (T next) {
      setState(() => onSelected(next));
      unawaited(StorageService.setEnum(storageKey, values, next));
    },
  );

  /// 季 / 集的写法下拉：选项就是输出例子（`1` / `S01` / `第一季` / `I`），
  /// 不写说明。
  ///
  /// 例子不跟着界面语言翻译 —— 它最终写进文件名，「英文界面下变成 Season 1」
  /// 反而会让同一批文件换个语言改出两种名字。
  Widget _formatDropdown<T extends Enum>({
    required List<T> values,
    required T value,
    required String Function(T) labelOf,
    required ValueChanged<T> onChanged,
  }) => EasyTextDropdown<T>(
    width: 84.0,
    value: value,
    items: <TextDropdownItem<T>>[
      for (final T item in values)
        TextDropdownItem<T>(item, label: labelOf(item)),
    ],
    onChanged: onChanged,
  );

  /// 下拉前面那一个字（季 / 集）：两个下拉长得一样，不点谁知道哪个是季。
  Widget _formatCaption(String label) => BaseText(
    context.tr(label),
    fontSize: 12,
    color: Theme.of(context).hintColor,
  );

  @override
  Widget build(BuildContext context) {
    return SettingCard(
      title: context.tr(AppL10n.rule),
      children: [
        _storageToggle(AppKeys.addSelf, AppL10n.addSelf),
        _storageToggle(AppKeys.addFirst, AppL10n.addFirst),
        _storageToggle(AppKeys.keepLnk, AppL10n.keepLnk),
        _providerToggle(
          AppL10n.swapLabel,
          ref.watch(isSwapLabelProvider),
          () => ref.read(isSwapLabelProvider.notifier).toggle(),
        ),
        _providerToggle(
          AppL10n.hiddenUnit,
          ref.watch(isHiddenUnitProvider),
          () => ref.read(isHiddenUnitProvider.notifier).toggle(),
        ),
        _providerToggle(
          AppL10n.ellipsis,
          ref.watch(isEllipsisMiddleProvider),
          () => ref.read(isEllipsisMiddleProvider.notifier).toggle(),
        ),
        _providerToggle(
          AppL10n.latinFirst,
          ref.watch(latinFirstProvider),
          () => ref.read(latinFirstProvider.notifier).toggle(),
        ),
        SettingMenu(
          label: context.tr(AppL10n.ruleDate),
          action: Row(
            spacing: AppNumber.spaceSmall,
            children: [
              _enumDropdown<RuleDate>(
                storageKey: AppKeys.ruleDate,
                values: RuleDate.values,
                value: ruleDate,
                width: 80.0,
                labelOf: (RuleDate item) => item.label,
                onSelected: (RuleDate value) => ruleDate = value,
              ),
              _enumDropdown<RuleDateSeparator>(
                storageKey: AppKeys.ruleDateSeparator,
                values: RuleDateSeparator.values,
                value: ruleDateSeparator,
                width: 100.0,
                labelOf: (RuleDateSeparator item) => item.label,
                onSelected: (RuleDateSeparator value) =>
                    ruleDateSeparator = value,
              ),
            ],
          ),
        ),
        SettingMenu(
          label: context.tr(AppL10n.thumbnailTime),
          action: SizedBox(
            width: 116,
            child: NumberInput(
              unit: context.tr(AppL10n.dateUnitSecond),
              value: thumbnailTime,
              min: 1,
              max: maxThumbnailSecond,
              onChanged: _setThumbnailTime,
            ),
          ),
        ),
        // 季 / 集写进文件名长什么样：两个下拉分别管季和集，改完立刻重算
        // （`renameParamsProvider` 里带着这两个值）。
        SettingMenu(
          label: context.tr(AppL10n.ruleTvNumber),
          action: Row(
            spacing: AppNumber.spaceSmall,
            children: [
              _formatCaption(AppL10n.tvRuleFieldSeason),
              _formatDropdown<TVSeasonFormat>(
                values: TVSeasonFormat.values,
                value: ref.watch(seasonFormatProvider),
                labelOf: (TVSeasonFormat item) => item.example,
                onChanged: (TVSeasonFormat value) =>
                    ref.read(seasonFormatProvider.notifier).update(value),
              ),
              const SizedBox(width: AppNumber.spaceSmall),
              _formatCaption(AppL10n.tvRuleFieldEpisode),
              _formatDropdown<TVNumberFormat>(
                values: TVNumberFormat.values,
                value: ref.watch(episodeFormatProvider),
                labelOf: (TVNumberFormat item) =>
                    item.example(prefix: 'E', unit: '集'),
                onChanged: (TVNumberFormat value) =>
                    ref.read(episodeFormatProvider.notifier).update(value),
              ),
            ],
          ),
        ),
        _storageToggle(AppKeys.cancelRename, AppL10n.cancelRename),
        _storageToggle(AppKeys.autoRename, AppL10n.autoRename),
        SettingMenu(
          label: context.tr(AppL10n.renameFormat),
          action: Row(
            spacing: AppNumber.spaceSmall,
            children: [
              SizedBox(
                width: 80,
                child: EasyInput(
                  value: renamePrefix,
                  hintText: context.tr(AppL10n.prefix),
                  onChanged: (value) {
                    setState(() => renamePrefix = value);
                    unawaited(
                      StorageService.setString(AppKeys.autoRenamePrefix, value),
                    );
                  },
                ),
              ),
              SizedBox(
                width: 116,
                child: NumberInput(
                  unit: context.tr(AppL10n.digit),
                  value: renameNum,
                  min: 1,
                  onChanged: (value) {
                    setState(() => renameNum = value);
                    unawaited(
                      StorageService.setInt(AppKeys.autoRenameNum, value),
                    );
                  },
                ),
              ),
              SizedBox(
                width: 80,
                child: EasyInput(
                  value: renameSuffix,
                  hintText: context.tr(AppL10n.suffix),
                  onChanged: (value) {
                    setState(() => renameSuffix = value);
                    unawaited(
                      StorageService.setString(AppKeys.autoRenameSuffix, value),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
