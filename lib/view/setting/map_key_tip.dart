import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/address.dart';
import 'package:once_power/core/dialog.dart';
import 'package:once_power/enmu/app.dart';
import 'package:once_power/widget/base/dialog.dart';
import 'package:once_power/widget/base/text.dart';

/// 勾了重命名里的「位置」，但还没填地图 Key。
///
/// 只在勾选这个动作时提醒一次：没 Key 不算出错（名字里照样写经纬度），
/// 而悬停看详情是高频动作，每次都弹窗会很烦，所以那里始终静默。
/// 本次运行提醒过就不再弹；想回头填的，点「位置」旁边那颗钥匙图标即可。
bool _shownThisRun = false;

Future<void> showMapKeyTip(BuildContext context) async {
  if (_shownThisRun || hasMapKey()) return;
  _shownThisRun = true;
  final bool? go = await showDialog<bool>(
    context: context,
    builder: (BuildContext _) => const _MapKeyTipDialog(),
  );
  if (go != true || !context.mounted) return;
  showSettingView(context, tab: SettingType.key);
}

class _MapKeyTipDialog extends StatelessWidget {
  const _MapKeyTipDialog();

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
            BaseText(context.tr(AppL10n.mapTipTitle), fontSize: 16),
            const SizedBox(height: AppNumber.spaceMedium),
            BaseText(
              context.tr(AppL10n.mapTipBody),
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
