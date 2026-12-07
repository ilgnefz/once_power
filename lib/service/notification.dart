import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:window_manager/window_manager.dart';

import 'package:once_power/constant/key.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/text.dart';
import 'package:once_power/service/storage.dart';
import 'package:once_power/service/window.dart';

/// 系统通知：任务在后台跑完时发一条，让切走的顾客知道回来看看。
///
/// 和应用内那套通知（`core/notification.dart`）是两回事：这里只发「已完成」，
/// 不显示进度、不占界面。要不要发由 [AppKeys.sendNotification] 决定，且只在
/// 窗口不在前台时发 —— 人还看着界面就没必要再弹一条系统级的。
class NotificationService {
  const NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  /// Windows 要求一个固定的 GUID 标识通知来源；换版本别改，不然系统当成
  /// 另一个应用，之前的通知权限设置会丢。
  static const String _windowsGuid = '0192f62a-b72c-4ccc-87fc-964ba90509a1';

  static bool _initialized = false;

  /// 在 `AppConfig.init()` 里调用一次。
  static Future<void> init() async {
    if (_initialized) return;
    await _plugin.initialize(
      settings: InitializationSettings(
        windows: WindowsInitializationSettings(
          appName: AppText.appName,
          appUserModelId: 'OncePower.OncePower.Desktop',
          guid: _windowsGuid,
        ),
        macOS: const DarwinInitializationSettings(),
        linux: const LinuxInitializationSettings(defaultActionName: 'Open'),
      ),
    );
    _initialized = true;
  }

  /// 任务收尾时调用：开关打开、且窗口不在前台才发。
  ///
  /// 「在后台」= 窗口不可见或已最小化，或焦点不在本窗口（人切到别的软件了）。
  /// 窗口对象取不到时按前台处理，宁可不发也不误报。
  static Future<void> notifyIfBackground() async {
    if (!StorageService.getBoolDefault(AppKeys.sendNotification)) return;

    final Window? window = WindowService.window;
    if (window == null) return;
    final bool inBackground =
        !window.isVisible || window.isMinimized || !window.isFocused;
    if (!inBackground) return;

    if (!_initialized) await init();
    await _plugin.show(
      id: 0,
      title: AppText.appName,
      body: tr(AppL10n.notifyTaskDone),
      notificationDetails: NotificationDetails(
        windows: const WindowsNotificationDetails(),
        macOS: const DarwinNotificationDetails(),
        linux: LinuxNotificationDetails(),
      ),
    );
  }
}
