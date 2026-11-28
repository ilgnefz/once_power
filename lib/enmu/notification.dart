import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/icon.dart';

enum NotificationType { success, error, info }

extension NotificationTypeExtension on NotificationType {
  String get icon {
    switch (this) {
      case NotificationType.success:
        return AppIcons.success;
      case NotificationType.error:
        return AppIcons.error;
      case NotificationType.info:
        return AppIcons.warning;
    }
  }

  Color get color {
    switch (this) {
      case NotificationType.success:
        return Colors.green;
      case NotificationType.error:
        return Colors.red;
      case NotificationType.info:
        return Colors.blue;
    }
  }

  Duration get duration {
    switch (this) {
      case NotificationType.success:
        return Duration(seconds: 3);
      case NotificationType.error:
        return Duration(seconds: 9999);
      case NotificationType.info:
        return Duration(seconds: 5);
    }
  }
}
