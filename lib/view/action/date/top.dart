import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/update/update.dart' show updateName;
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/widget/base/text.dart';

/// 日期页顶栏：标题 + 退出日期模式。
class DateTop extends ConsumerWidget {
  const DateTop({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      height: AppNumber.topHeight,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: AppNumber.padding),
            child: BaseText(context.tr(AppL10n.dateTitle)),
          ),
          TextButton(
            onPressed: () {
              ref.read(isDateModeProvider.notifier).update(false);
              updateName(ref);
            },
            child: BaseText(context.tr(AppL10n.dateExit), fontSize: 14),
          ),
        ],
      ),
    );
  }
}
