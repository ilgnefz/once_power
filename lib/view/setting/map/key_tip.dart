import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/widget/base/dialog.dart';
import 'package:once_power/widget/base/text.dart';

/// 缺 Key 时的提醒：告诉用户去哪填，给「稍后 / 去设置」两个选择。
///
/// 打开入口统一在 `core/dialog.dart` 的 `showKeyMissingTip`；弹窗按钮的文案
/// 地图和影视共用。
class KeyMissingTipDialog extends StatelessWidget {
  const KeyMissingTipDialog({
    super.key,
    required this.title,
    required this.body,
  });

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
