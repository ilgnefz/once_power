import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/notification.dart';
import 'package:once_power/core/tv_info_cache.dart';
import 'package:once_power/enmu/tv.dart';
import 'package:once_power/enmu/tv_info.dart';
import 'package:once_power/model/tv.dart';
import 'package:once_power/provider/tv.dart';
import 'package:once_power/provider/tv_info.dart';
import 'package:once_power/widget/base/button.dart';

import '../add.dart';
import '../pick.dart';
import 'list.dart';
import 'search.dart';

class TVAction extends ConsumerWidget {
  const TVAction({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool fetching = ref
        .watch(tvInfoGroupsProvider)
        .values
        .any((TVInfoState state) => state.loading);
    return Padding(
      padding: const .symmetric(vertical: AppNumber.spaceMedium),
      child: Column(
        children: [
          const TVSearch(),
          const SizedBox(height: AppNumber.spaceSmall),
          Expanded(
            child: SingleChildScrollView(
              child: Column(children: [const TVList()]),
            ),
          ),
          const SizedBox(height: AppNumber.spaceSmall),
          Padding(
            padding: const .symmetric(horizontal: AppNumber.padding),
            child: Row(
              children: [
                const Spacer(),
                // 一次把每个分组都查一遍：候选默认选第一条。
                EasyButton(
                  label: context.tr(
                    fetching ? AppL10n.tvFetching : AppL10n.tvFetch,
                  ),
                  onPressed: fetching ? () {} : () => _fetch(context, ref),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppNumber.spaceSmall),
          const AddGroup(),
          const SizedBox(height: AppNumber.spaceSmall),
          const PickerGroup(),
        ],
      ),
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
      showErrorNotification(
        context.tr(AppL10n.tvKeyMissing),
        context.tr(AppL10n.tvNeedKey),
      );
    }
    unawaited(ref.read(tvInfoGroupsProvider.notifier).fetchAll(groups));
  }
}
