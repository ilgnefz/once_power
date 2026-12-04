import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/core/dialog.dart';
import 'package:once_power/core/notification.dart';
import 'package:once_power/core/tv_info_cache.dart';
import 'package:once_power/enmu/app.dart';
import 'package:once_power/enmu/tv.dart';
import 'package:once_power/enmu/tv_info.dart';
import 'package:once_power/model/tv.dart';
import 'package:once_power/provider/tv.dart';
import 'package:once_power/provider/tv_info.dart';
import 'package:once_power/view/setting/map.dart';
import 'package:once_power/widget/base/button.dart';

/// 侧边栏的「获取」按钮：每个认得出片名的分组各查一次。
///
/// 查询中按按钮也是空操作，避免同一批分组重复发请求；按钮文案同时切成
/// 「获取中」，给用户一个正在跑的信号。
class FetchButton extends ConsumerWidget {
  const FetchButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool fetching = ref
        .watch(tvInfoGroupsProvider)
        .values
        .any((TVInfoState state) => state.loading);
    return EasyButton(
      label: context.tr(fetching ? AppL10n.tvFetching : AppL10n.tvFetch),
      onPressed: fetching ? () {} : () => _fetch(context, ref),
    );
  }

  /// 点「获取」：每个认得出片名的分组各查一次。
  void _fetch(BuildContext context, WidgetRef ref) {
    final List<TVGroup> groups = ref.read(tvGroupsProvider);
    if (groups.isEmpty) {
      showInfoNotification(context.tr(AppL10n.tvNoVideo), '');
      return;
    }
    final List<TVGroup> targets = <TVGroup>[
      for (final TVGroup group in groups)
        if (group.kind.tmdbMedia != null) group,
    ];
    if (targets.isEmpty) return;
    // 全部命中缓存时，没 Key 也能看之前查到的结果；只有还需要发请求时才提示。
    if (tvInfoKey() == null &&
        targets.any((TVGroup group) => !hasTVInfoCache(group))) {
      unawaited(_showKeyTip(context));
    }
    unawaited(ref.read(tvInfoGroupsProvider.notifier).fetchAll(groups));
  }

  /// 和地图 Key 一样：本次运行只提醒一次，给「去设置」直达影视资料页。
  static bool _shownKeyTip = false;

  static Future<void> _showKeyTip(BuildContext context) async {
    if (_shownKeyTip) return;
    _shownKeyTip = true;
    final bool go = await showKeyMissingTip(
      context,
      title: context.tr(AppL10n.tvKeyMissing),
      body: context.tr(AppL10n.tvNeedKey),
    );
    if (go && context.mounted) {
      showSettingView(context, tab: SettingType.tvInfo);
    }
  }
}
