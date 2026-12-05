import 'dart:io';

import 'package:once_power/core/address.dart';
import 'package:once_power/core/app_log.dart';
import 'package:once_power/core/video_session.dart';
import 'package:window_manager/window_manager.dart';

Future<void> closeWindow() async {
  // 地址缓存是延迟写的：退出前补一次，别丢掉最后查到的几条。
  await flushAddressCache();
  // 这次运行没出错就把诊断日志收掉。放在 exit(0) 前面，exit 之后没有任何
  // Dart 代码会执行；崩溃时走不到这里，出事那份会留下。
  await AppLog.finish();
  clearVideoPlayerSessions();
  await windowManager.destroy();
  exit(0);
}
