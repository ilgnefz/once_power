import 'dart:io';

import 'package:once_power/core/address.dart';
import 'package:window_manager/window_manager.dart';

Future<void> closeWindow() async {
  // 地址缓存是延迟写的：退出前补一次，别丢掉最后查到的几条。
  await flushAddressCache();
  await windowManager.destroy();
  exit(0);
}
