import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/icon.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/constant/text.dart';
import 'package:once_power/service/package.dart';
import 'package:once_power/widget/setting/card.dart';
import 'package:once_power/widget/setting/click_text.dart';
import 'package:once_power/widget/setting/menu.dart';
import 'package:once_power/widget/setting/repo_button.dart';
import 'package:url_launcher/url_launcher.dart';

import 'check_update.dart';

class OtherView extends StatelessWidget {
  const OtherView({super.key});

  @override
  Widget build(BuildContext context) {
    return SettingCard(
      title: context.tr(AppL10n.other),
      children: [
        SettingMenu(
          label: '版本 v${PackageService.getVersion()}',
          action: const CheckUpdateButton(),
        ),
        SettingMenu(
          label: 'License',
          action: EasyClickText(
            label: 'GPL 3.0',
            onPressed: () async =>
                await launchUrl(Uri.parse(AppText.licenseUrl)),
          ),
        ),
        SettingMenu(
          label: '项目仓库',
          action: Row(
            spacing: AppNumber.spaceMedium,
            children: [
              RepoButton(icon: AppIcons.github, url: AppText.github),
              RepoButton(icon: AppIcons.gitee, url: AppText.gitee),
            ],
          ),
        ),
        const SizedBox(height: AppNumber.padding),
      ],
    );
  }
}
