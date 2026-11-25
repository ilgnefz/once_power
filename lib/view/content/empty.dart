import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/enmu/app.dart';
import 'package:once_power/enmu/date.dart';
import 'package:once_power/provider/input.dart';
import 'package:once_power/provider/switch.dart';
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:once_power/widget/base/text.dart';

class EmptyView extends ConsumerWidget {
  const EmptyView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Color color = Theme.of(context).colorScheme.primary;
    bool isOrganize = ref.watch(currentModeProvider).isOrganize;
    bool viewInfo = !isOrganize && ref.watch(isViewModeProvider);
    String label = context.tr(viewInfo ? AppL10n.empty2 : AppL10n.empty1);
    return Center(
      child: Column(
        spacing: AppNumber.spaceMedium,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedSwitcher(
            duration: Duration(milliseconds: 200),
            transitionBuilder: (child, animation) =>
                RotationTransition(turns: animation, child: child),
            child: Center(
              key: ValueKey(viewInfo),
              child: BaseIcon(
                icon: viewInfo
                    ? CupertinoIcons.photo_fill
                    : Icons.drive_folder_upload_rounded,
                size: 88,
                color: color,
              ),
            ),
          ),
          AnimatedSwitcher(
            duration: Duration(milliseconds: 200),
            transitionBuilder: (child, animation) =>
                ScaleTransition(scale: animation, child: child),
            child: BaseText(
              key: ValueKey(viewInfo),
              label,
              fontSize: 18,
              color: color,
            ),
          ),
          Column(
            children: [
              BaseText('匹配: ${ref.watch(matchProvider)}'),
              BaseText('修改: ${ref.watch(modifyProvider)}'),
              BaseText(
                '日期: ${ref.watch(dateDigitsProvider)} - ${ref.watch(currentDateProvider).label}',
              ),
              BaseText('前缀: ${ref.watch(prefixProvider)}'),
              BaseText(
                '序列: ${ref.watch(prefixDigitsProvider)} - ${ref.watch(prefixStartProvider)}',
              ),
              BaseText('后缀: ${ref.watch(suffixProvider)}'),
              BaseText(
                '序列: ${ref.watch(suffixDigitsProvider)} - ${ref.watch(suffixStartProvider)}',
              ),
              BaseText('扩展: ${ref.watch(extensionProvider)}'),
            ],
          ),
        ],
      ),
    );
  }
}
