import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/provider/scan.dart';
import 'package:once_power/widget/base/button.dart';
import 'package:once_power/widget/base/text.dart';

/// 扫描期间替代列表显示：进度 + 取消。
///
/// 只读 [scanProvider] 的状态，不持有订阅；取消走 `notifier.stop()`，
/// 已解析的条目会保留在列表里（取消 ≠ 清空）。
class LoadingView extends ConsumerWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final ScanState scan = ref.watch(scanProvider);
    return Center(
      child: FractionallySizedBox(
        widthFactor: .6,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: AppNumber.spaceMedium,
          children: [
            BaseText(
              context.tr(AppL10n.loading),
              fontSize: 14,
              color: theme.colorScheme.primary,
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppNumber.radiusSmall),
              child: LinearProgressIndicator(
                value: scan.progress,
                minHeight: 6,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: AppNumber.space,
              children: [
                BaseText('${scan.done} / ${scan.total}'),
                if (scan.error != null)
                  Flexible(
                    child: BaseText(
                      scan.error!,
                      color: theme.colorScheme.error,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
            SizedBox(
              width: 96,
              child: EasyButton(
                label: context.tr(AppL10n.dialogCancel),
                onPressed: ref.read(scanProvider.notifier).stop,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
