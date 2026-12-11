import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/service/update.dart';
import 'package:once_power/widget/base/dialog.dart';
import 'package:once_power/widget/base/frosted_dialog.dart';
import 'package:once_power/widget/base/text.dart';
import 'package:url_launcher/url_launcher.dart';

/// 按检查结果弹窗：有新版本时列出版本号和更新说明，并提供下载入口。
void showUpdateDialog(
  BuildContext context,
  UpdateResult result, {
  required String downloadUrl,
}) {
  switch (result) {
    case UpdateAvailable(:final String version, :final List<String> notes):
      _open(
        context,
        title: context.tr(AppL10n.updateFound),
        child: _UpdateNotes(version: version, notes: notes),
        action: context.tr(AppL10n.download),
        onAction: () async {
          await launchUrl(Uri.parse(downloadUrl));
        },
      );
    case UpdateLatest(:final String version):
      _open(
        context,
        title: context.tr(AppL10n.updateLatest),
        child: BaseText('v$version'),
      );
    case UpdateFailed(:final String message):
      _open(
        context,
        title: context.tr(AppL10n.updateFailed),
        child: BaseText(message),
      );
  }
}

void _open(
  BuildContext context, {
  required String title,
  required Widget child,
  String? action,
  Future<void> Function()? onAction,
}) {
  showFrostedCompactDialog<void>(
    context: context,
    builder: (BuildContext _) => _UpdateDialog(
      title: title,
      action: action,
      onAction: onAction,
      child: child,
    ),
  );
}

/// 检查结果弹窗：一个「确定」，有新版本时换成「下载」并多一个「取消」。
class _UpdateDialog extends StatelessWidget {
  const _UpdateDialog({
    required this.title,
    required this.child,
    this.action,
    this.onAction,
  });

  final String title;
  final Widget child;
  final String? action;
  final Future<void> Function()? onAction;

  @override
  Widget build(BuildContext context) {
    return BaseDialog(
      child: Padding(
        padding: const .symmetric(vertical: AppNumber.padding),
        child: Column(
          mainAxisSize: .min,
          children: <Widget>[
            SizedBox(
              height: AppNumber.widgetHeight,
              child: BaseText(title, fontSize: 16),
            ),
            const SizedBox(height: AppNumber.spaceMedium),
            Flexible(
              child: SingleChildScrollView(
                padding: const .symmetric(horizontal: AppNumber.padding),
                child: child,
              ),
            ),
            const SizedBox(height: AppNumber.space),
            Padding(
              padding: const .symmetric(horizontal: AppNumber.padding),
              child: Row(
                mainAxisAlignment: .end,
                spacing: AppNumber.spaceSmall,
                children: <Widget>[
                  if (action != null)
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(context.tr(AppL10n.dialogCancel)),
                    ),
                  TextButton(
                    onPressed: () async {
                      Navigator.of(context).pop();
                      await onAction?.call();
                    },
                    child: Text(action ?? context.tr(AppL10n.ok)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 新版本的版本号 + 更新说明。
class _UpdateNotes extends StatelessWidget {
  const _UpdateNotes({required this.version, required this.notes});

  final String version;
  final List<String> notes;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      spacing: AppNumber.spaceSmall,
      children: <Widget>[
        BaseText('v$version', fontWeight: .w500),
        for (int i = 0; i < notes.length; i++)
          BaseText('${i + 1}. ${notes[i]}', maxLines: null, textAlign: .left),
      ],
    );
  }
}
