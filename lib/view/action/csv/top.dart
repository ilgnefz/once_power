import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/update/update.dart';
import 'package:once_power/provider/csv.dart';
import 'package:once_power/widget/base/icon.dart';

/// CSV 页顶栏：显示当前用哪列当原名，右侧退出 CSV 模式。
class CSVTop extends ConsumerWidget {
  const CSVTop({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    return SizedBox(
      height: AppNumber.topHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppNumber.padding),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            RichText(
              text: TextSpan(
                text: '${context.tr(AppL10n.csvTitle)} ',
                style: theme.textTheme.bodyMedium,
                children: [
                  TextSpan(
                    text: ref.watch(cSVNameColumnProvider),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
            // 主动点退出是直接清映射表，走不到 exitCSVMode 的互斥提示分支。
            ClickIcon(
              size: 20,
              iconSize: 16,
              icon: Icons.close_rounded,
              color: Colors.grey,
              onPressed: () {
                ref.read(cSVDataProvider.notifier).clear();
                updateName(ref);
              },
            ),
          ],
        ),
      ),
    );
  }
}
