import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/address.dart';
import 'package:once_power/core/dialog.dart';
import 'package:once_power/enmu/app.dart';
import 'package:once_power/widget/base/dialog.dart';
import 'package:once_power/widget/base/frosted_dialog.dart';
import 'package:once_power/widget/base/text.dart';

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
