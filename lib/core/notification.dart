import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_notification/flutter_notification.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/enmu/notification.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:once_power/widget/base/text.dart';

void baseNotification(NotificationType type, String title, String message) {
  NotificationCenter.custom(
    Row(
      spacing: AppNumber.spaceSmall,
      crossAxisAlignment: .start,
      children: [
        BaseIcon(svg: type.icon, color: type.color),
        Expanded(
          child: Column(
            spacing: AppNumber.spaceSmall,
            crossAxisAlignment: .start,
            children: [
              BaseText(title, color: type.color),
              // 只有标题的通知很常见（错误提示的正文就是标题），别留一行空白。
              if (message.isNotEmpty)
                BaseText(message, maxLines: null, fontSize: 13),
            ],
          ),
        ),
      ],
    ),
    duration: type.duration,
  );
}

void showSuccessNotification(String title, String message) =>
    baseNotification(NotificationType.success, title, message);

void showErrorNotification(String title, String message) =>
    baseNotification(NotificationType.error, title, message);

void showInfoNotification(String title, String message) =>
    baseNotification(NotificationType.info, title, message);

void showNotification() {
  NotificationCenter.success('已保存', message: '3 个文件已同步');
  showSuccessNotification('已保存', '3 个文件已同步');
  showErrorNotification('错误', '文件同步失败');
  showInfoNotification('提示', '文件同步失败');
}

// void showProgressNotification(String title, String message) =>
//     baseNotification(NotificationType.info, title, message);

void showOpenErrorNotification(String message) {
  showErrorNotification(tr(AppL10n.dialogOpenError), message);
}
