import 'dart:async';
import 'dart:ui' show FrameTiming;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/config/language.dart';
import 'package:once_power/constant/text.dart';
import 'package:once_power/enmu/app.dart';
import 'package:once_power/service/window.dart';
import 'package:once_power/view/home.dart';

import 'config/app.dart';
import 'config/theme/theme.dart';
import 'model/appearance.dart';
import 'provider/value.dart';
import 'widget/base/notification.dart';

// TODO: 实时监测和修改上传的txt和csv文件
// TODO: 测试封面生成方向

Future<void> main(List<String> args) async {
  await AppConfig.init(args);
  // 预览会提前把邻近几张原图解码进缓存；默认 100MB 装不下几张，
  // 刚预加载的马上被挤出去，翻页还是卡。
  PaintingBinding.instance.imageCache.maximumSizeBytes = 512 << 20;
  runApp(
    ProviderScope(
      child: EasyLocalization(
        fallbackLocale: LanguageConfig.fallbackLocale,
        startLocale: LanguageConfig.startLocale,
        child: const MyApp(),
      ),
    ),
  );
  unawaited(_revealWindow());
}

/// 首帧光栅化完之后再显示窗口。
///
/// `timings` 是光栅化结束才回报的，等它等于等「这一帧真的画出来了」，
/// 窗口出现的第一眼就是完整界面。窗口在 `WindowService.init` 里已经藏起来。
Future<void> _revealWindow() async {
  final Completer<void> painted = Completer<void>();
  void onTimings(List<FrameTiming> timings) {
    if (!painted.isCompleted) painted.complete();
  }

  SchedulerBinding.instance.addTimingsCallback(onTimings);
  // 兜个底：万一帧没回报，也别让窗口一直不出来。
  await painted.future.timeout(const Duration(seconds: 3), onTimeout: () {});
  SchedulerBinding.instance.removeTimingsCallback(onTimings);
  WindowService.reveal();
  // 插件通道的初始化放到窗口出来之后：版本号只有日志用，通知也只有任务
  // 收尾才用，没必要占着首帧。
  unawaited(AppConfig.initDeferred());
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppearanceSettings appearance = ref.watch(appearanceProvider);
    return MaterialApp(
      title: AppText.appName,
      debugShowCheckedModeBanner: false,
      themeMode: appearance.theme.mode,
      theme: ThemeConfig.light(appearance),
      darkTheme: ThemeConfig.dark(appearance),
      localizationsDelegates: [
        ...context.localizationDelegates,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        // GlobalWidgetsLocalizations.delegate, // 文本方向
      ],
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      builder: (BuildContext context, Widget? child) =>
          NotificationBuilder(child: child ?? const SizedBox.shrink()),
      home: const HomeView(),
    );
  }
}
