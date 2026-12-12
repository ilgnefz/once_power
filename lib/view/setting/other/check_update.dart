import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/constant/text.dart';
import 'package:once_power/core/dialog.dart';
import 'package:once_power/service/update.dart';
import 'package:once_power/widget/base/text.dart';
import 'package:once_power/widget/setting/click_text.dart';

/// 设置页的「检查更新」：拉 `version.json` 和当前版本比较。
///
/// 中文简体走 Gitee，其他语言走 GitHub（见 [checkForUpdate]）；下载按钮也跳
/// 对应的 release 页面。
class CheckUpdateButton extends StatefulWidget {
  const CheckUpdateButton({super.key});

  @override
  State<CheckUpdateButton> createState() => _CheckUpdateButtonState();
}

class _CheckUpdateButtonState extends State<CheckUpdateButton> {
  bool _checking = false;

  Future<void> _check() async {
    if (_checking) return;
    // 语言在发请求前定下来：中途切语言不影响这一轮用哪个源。
    final bool useGitee = context.locale.languageCode == 'zh';
    setState(() => _checking = true);
    final UpdateResult result = await checkForUpdate(useGitee: useGitee);
    if (!mounted) return;
    setState(() => _checking = false);
    showUpdateDialog(
      context,
      result,
      downloadUrl: useGitee ? AppText.giteeDownload : AppText.githubDownload,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return Row(
        spacing: AppNumber.spaceSmall,
        children: <Widget>[
          BaseText(context.tr(AppL10n.checking)),
          const SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ],
      );
    }
    return EasyClickText(
      label: context.tr(AppL10n.check),
      onPressed: _check,
    );
  }
}
