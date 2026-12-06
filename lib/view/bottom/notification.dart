import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:once_power/constant/icon.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/notification.dart' show runtimeErrors;
import 'package:once_power/widget/base/popover.dart';
import 'package:once_power/widget/base/text.dart';
import 'package:once_power/widget/bottom/icon.dart';

/// 底部通知按钮：悬停回看本次运行弹过的所有错误。
///
/// 错误只存在内存里（见 core/notification.dart），软件一关就空。这里用
/// ValueListenableBuilder 而不是 provider：错误可能从任何页面弹出来，这样
/// 不必让每一处都拿到 ref 才能刷新气泡。
class NotificationButton extends ConsumerWidget {
  const NotificationButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    return ValueListenableBuilder<List<String>>(
      valueListenable: runtimeErrors,
      builder: (BuildContext context, List<String> errors, Widget? child) {
        return EasyPopover(
          content: Material(
            color: theme.scaffoldBackgroundColor,
            borderRadius: BorderRadius.circular(AppNumber.radius),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360, maxHeight: 360),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final String error in errors)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppNumber.paddingMedium,
                          vertical: 6.0,
                        ),
                        child: BaseText(
                          error,
                          maxLines: null,
                          fontSize: 12,
                          color: theme.colorScheme.error,
                        ),
                      ),
                    if (errors.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppNumber.paddingMedium,
                          vertical: 6.0,
                        ),
                        child: BaseText(
                          context.tr(AppL10n.noError),
                          fontSize: 12,
                          color: theme.hintColor,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          child: child!,
        );
      },
      child: BottomClickIcon(
        tip: context.tr(AppL10n.notificationTip),
        svg: AppIcons.bell,
        onPressed: () {},
      ),
    );
  }
}
