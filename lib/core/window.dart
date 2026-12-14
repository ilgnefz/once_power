import 'dart:io';

import 'package:once_power/core/address.dart';
import 'package:once_power/core/app_log.dart';
import 'package:once_power/core/video_session.dart';
import 'package:once_power/service/window.dart';

/// 退出前收尾。
///
/// 由关窗请求触发（见 `view/window.dart`）。window_manager 0.5.x 下窗口默认
/// 一收到 WM_CLOSE 就销毁，所以启动时调了 `setPreventClose(true)`：原生侧只
/// 通知一声、不销毁窗口，这里的异步清理才写得完。`exit(0)` 放最后 —— 有托盘
/// 时关掉窗口不一定退出应用。
Future<void> closeWindow() async {
  // 窗口还活着的时候才能读到尺寸和坐标，先记下来给下次启动用。
  await WindowService.saveBounds();
  // 地址缓存是延迟写的：退出前补一次，别丢掉最后查到的几条。
  await flushAddressCache();
  // 这次运行没出错就把诊断日志收掉。放在 exit(0) 前面，exit 之后没有任何
  // Dart 代码会执行；崩溃时走不到这里，出事那份会留下。
  await AppLog.finish();
  clearVideoPlayerSessions();
  exit(0);
}
