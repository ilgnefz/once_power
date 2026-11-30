import 'package:flutter_notification/flutter_notification.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';

class NotificationService extends StatelessWidget {
  const NotificationService({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return NotificationHost(
      style: const NotificationStyle(
        width: 320.0,
        position: .bottomRight,
        showProgress: false,
        padding: .symmetric(
          horizontal: AppNumber.padding,
          vertical: AppNumber.paddingMedium,
        ),
        margin: .only(
          right: AppNumber.paddingSmall,
          bottom: AppNumber.bottomBarHeight + AppNumber.paddingSmall,
        ),
      ),
      child: child,
    );
  }
}
