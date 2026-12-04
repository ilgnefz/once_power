import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_dropdown/flutter_dropdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/address.dart';
import 'package:once_power/core/dialog.dart';
import 'package:once_power/core/notification.dart';
import 'package:once_power/enmu/app.dart';
import 'package:once_power/enmu/map.dart';
import 'package:once_power/network/address.dart';
import 'package:once_power/provider/address.dart';
import 'package:once_power/service/storage.dart';
import 'package:once_power/widget/action/input.dart';
import 'package:once_power/widget/base/dialog.dart';
import 'package:once_power/widget/base/frosted_dialog.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:once_power/widget/base/text.dart';
import 'package:once_power/widget/setting/card.dart';
import 'package:once_power/widget/setting/click_text.dart';
import 'package:once_power/widget/setting/menu.dart';
import 'package:url_launcher/url_launcher.dart';

/// 设置 → 地图密钥：高德 / 腾讯 / Google / OpenCage / Geoapify / Nominatim。
///
/// 密钥只用来把照片 EXIF 里的坐标换成文字地址（文件详情、重命名的「位置」），
/// 存在本地、不上传别处。没填也能正常用，只是这些地方退回显示经纬度。
///
/// 每家服务商各存一份 Key：切换下拉框时输入框换成对应那一份，互不覆盖。
/// Nominatim 免 Key，省掉这一行、换成一句使用条款的说明。
///
/// 「验证」用各家坐标系里的样例坐标真发一次请求（国内五角场、境外时代广场）：
/// Key 填错、没开服务、额度用完，都能当场看到服务商返回的原因，不用等悬停时
/// 才发现。
class MapKeyView extends ConsumerStatefulWidget {
  const MapKeyView({super.key});

  @override
  ConsumerState<MapKeyView> createState() => _MapKeyViewState();
}

class _MapKeyViewState extends ConsumerState<MapKeyView> {
  late MapService service = currentMapService();

  /// 每个服务商各自的 Key。一次读全，切下拉框不用再碰存储。
  /// 不用 Key 的服务商（Nominatim）不在表里。
  late final Map<MapService, String> _keys = {
    for (final MapService value in MapService.values)
      if (value.storageKey != null)
        value: StorageService.getString(value.storageKey!) ?? '',
  };

  /// 改过但还没落盘的服务商。
  final Set<MapService> _dirty = <MapService>{};

  bool verifying = false;

  /// 密钥默认遮起来：设置页经常被截屏、录屏。
  bool obscure = true;

  /// 每敲一个字符就写一次盘太浪费，停手再存；退出页面时补一次。
  Timer? _saveTimer;

  String get key => _keys[service] ?? '';

  void _onChanged(String value) {
    // 不用 Key 的服务商没有这一行，理论上不会走到这儿。
    if (service.storageKey == null) return;
    setState(() => _keys[service] = value);
    _dirty.add(service);
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 400), _flush);
  }

  /// 把改过的 Key 落盘。[notify] 传 false 用于 dispose —— 那时 Ref 已经不能用了。
  void _flush({bool notify = true}) {
    _saveTimer?.cancel();
    _saveTimer = null;
    if (_dirty.isEmpty) return;
    final Map<MapService, String> values = {
      for (final MapService value in _dirty) value: (_keys[value] ?? '').trim(),
    };
    _dirty.clear();
    for (final MapEntry<MapService, String> entry in values.entries) {
      final String? storageKey = entry.key.storageKey;
      if (storageKey == null) continue;
      unawaited(StorageService.setString(storageKey, entry.value));
    }
    if (!notify) return;
    // 换了 Key，之前查失败的坐标值得再试一次。
    ref.read(addressLookupProvider.notifier).resetFailures();
  }

  @override
  void dispose() {
    // 改完立刻关掉设置页时，防抖还没到点，这里补存一次。
    _flush(notify: false);
    super.dispose();
  }

  void _onServiceChanged(MapService value) {
    if (value == service) return;
    // 先把上一家的改动存好，再换输入框里的那份 Key。
    _flush();
    setState(() {
      service = value;
      verifying = false;
    });
    unawaited(saveMapService(value));
    // 地址缓存按服务商分开存，切换后列表里那些位置要换成新服务商的措辞。
    ref.read(addressLookupProvider.notifier).switchService(value);
  }

  Future<void> _verify() async {
    if (verifying) return;
    final MapService target = service;
    final String value = key.trim();
    if (target.requiresKey && value.isEmpty) {
      showInfoNotification(context.tr(AppL10n.mapEmpty), '');
      return;
    }
    _flush();
    setState(() => verifying = true);
    // 国内两家用五角场（GCJ-02），境外四家用时代广场（WGS-84）。
    final ({double longitude, double latitude}) sample = target.sample;
    final AddressResult result = await reverseGeocode(
      longitude: sample.longitude,
      latitude: sample.latitude,
      key: value,
      service: target,
    );
    if (!mounted) return;
    setState(() => verifying = false);
    if (!result.isOk) {
      showErrorNotification(context.tr(AppL10n.mapFail), result.info ?? '');
      return;
    }
    // 样例坐标的地址顺手记下：用户验证完去看照片，至少这一带是现成的。
    rememberAddress(
      target,
      coordinateKey(sample.longitude, sample.latitude),
      result.address!,
    );
    ref.read(addressLookupProvider.notifier).reload();
    showSuccessNotification(context.tr(AppL10n.mapOk), result.address!);
  }

  void _clearCache() {
    addressCache.clear();
    unawaited(saveAddressCache());
    // 同步清掉内存里的那份，不然已经弹出来的详情还会显示旧地址，要到重启
    // 才消失。
    ref.read(addressLookupProvider.notifier).clear();
    showSuccessNotification(context.tr(AppL10n.mapCleared), '');
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return SettingCard(
      title: context.tr(AppL10n.apiKey),
      spacing: 0.0,
      children: [
        SettingMenu<MapService>.dropdown(
          label: context.tr(AppL10n.mapProvider),
          value: service,
          width: 148.0,
          items: MapService.values.map((MapService value) {
            return TextDropdownItem<MapService>(value, label: value.label);
          }).toList(),
          onChanged: _onServiceChanged,
        ),
        const SizedBox(height: AppNumber.spaceMedium),
        if (service.requiresKey)
          SettingMenu(
            label: context.tr(AppL10n.mapKeyLabel),
            action: SizedBox(
              width: 320.0,
              child: EasyInput(
                value: key,
                obscureText: obscure,
                hintText: context.tr(AppL10n.mapHint),
                onChanged: _onChanged,
                suffix: ClickIcon(
                  icon: obscure
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  iconSize: 16,
                  size: 24,
                  onPressed: () => setState(() => obscure = !obscure),
                ),
              ),
            ),
          )
        else
          // 免 Key 的服务商（Nominatim）没得填，换成一句使用条款的说明。
          BaseText(
            context.tr(AppL10n.mapNoKeyHint),
            maxLines: null,
            fontSize: 13,
            color: theme.hintColor,
          ),
        const SizedBox(height: AppNumber.spaceMedium),
        BaseText(
          context.tr(AppL10n.mapDesc),
          maxLines: null,
          fontSize: 13,
          color: theme.hintColor,
        ),
        Row(
          mainAxisAlignment: .end,
          spacing: AppNumber.space,
          children: [
            if (service.keyUrl != null)
              EasyClickText(
                label: context.tr(AppL10n.mapApply),
                onPressed: () =>
                    unawaited(launchUrl(Uri.parse(service.keyUrl!))),
              ),
            // 固定宽度：验证中/验证来回切换文案时，两边的按钮不会左右跳。
            SizedBox(
              width: 76,
              child: EasyClickText(
                label: context.tr(
                  verifying ? AppL10n.mapVerifying : AppL10n.mapVerify,
                ),
                onPressed: _verify,
              ),
            ),
            EasyClickText(
              label: context.tr(AppL10n.mapClear),
              onPressed: _clearCache,
            ),
          ],
        ),
      ],
    );
  }
}

/* ---------------------------- 地图 Key 提醒 ---------------------------- */

/// 缺 Key 时的统一提醒：告诉用户去哪填，给「稍后 / 去设置」两个选择。
/// 返回 true 表示用户点了「去设置」；弹窗按钮的文案地图和影视共用。
Future<bool> showKeyMissingTip(
  BuildContext context, {
  required String title,
  required String body,
}) async {
  final bool? go = await showFrostedCompactDialog<bool>(
    context: context,
    builder: (BuildContext _) => _KeyMissingTipDialog(title: title, body: body),
  );
  return go == true && context.mounted;
}

class _KeyMissingTipDialog extends StatelessWidget {
  const _KeyMissingTipDialog({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    ThemeData theme = Theme.of(context);
    return BaseDialog(
      width: 420,
      child: Padding(
        padding: const .all(AppNumber.padding),
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .start,
          children: [
            BaseText(title, fontSize: 16),
            const SizedBox(height: AppNumber.spaceMedium),
            BaseText(
              body,
              maxLines: null,
              fontSize: 13,
              color: theme.hintColor,
            ),
            const SizedBox(height: AppNumber.space),
            Row(
              children: [
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(context.tr(AppL10n.mapTipLater)),
                ),
                const SizedBox(width: AppNumber.spaceSmall),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: Text(context.tr(AppL10n.mapTipGo)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 勾了重命名里的「位置」，但还没填地图 Key。
///
/// 只在勾选这个动作时提醒一次：没 Key 不算出错（名字里照样写经纬度），
/// 而悬停看详情是高频动作，每次都弹窗会很烦，所以那里始终静默。
/// 本次运行提醒过就不再弹；想回头填的，点「位置」旁边那颗钥匙图标即可。
bool _shownMapKeyTip = false;

Future<void> showMapKeyTip(BuildContext context) async {
  if (_shownMapKeyTip || hasMapKey()) return;
  _shownMapKeyTip = true;
  final bool go = await showKeyMissingTip(
    context,
    title: context.tr(AppL10n.mapTipTitle),
    body: context.tr(AppL10n.mapTipBody),
  );
  if (!go || !context.mounted) return;
  showSettingView(context, tab: SettingType.key);
}
