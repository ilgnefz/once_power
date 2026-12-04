import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/core/notification.dart';
import 'package:once_power/enmu/tv.dart';
import 'package:once_power/model/tv.dart';
import 'package:once_power/provider/tv.dart';
import 'package:once_power/view/content/tv/tv_rename_dialog.dart';
import 'package:once_power/widget/base/button.dart';

class TVAddButton extends ConsumerWidget {
  const TVAddButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return EasyButton(
      label: context.tr(AppL10n.tvAddGroup),
      onPressed: () => _add(context, ref),
    );
  }

  void _add(BuildContext context, WidgetRef ref) {
    if (ref.read(tvGroupsProvider).isEmpty) {
      showInfoNotification(context.tr(AppL10n.tvNoVideo), '');
      return;
    }
    showTvAddDialog(context, (String name, TVKind kind) {
      // 现成的分组 id 在这里读、作为参数传进去：`TvGroupLayout` 自己读
      // `tvGroupsProvider` 会构成循环依赖（后者 watch 前者）。
      final String? id = ref
          .read(tvGroupLayoutProvider.notifier)
          .add(
            name,
            kind,
            existing: <String>[
              for (final TVGroup group in ref.read(tvGroupsProvider)) group.id,
            ],
          );
      if (id == null) {
        showInfoNotification(
          context.tr(
            AppL10n.tvGroupExists,
            namedArgs: <String, String>{'name': name},
          ),
          '',
        );
      }
    });
  }
}
