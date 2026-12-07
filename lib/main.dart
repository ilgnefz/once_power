import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/config/language.dart';
import 'package:once_power/constant/text.dart';
import 'package:once_power/enmu/app.dart';
import 'package:once_power/view/home.dart';

import 'config/app.dart';
import 'config/theme/theme.dart';
import 'model/appearance.dart';
import 'provider/value.dart';
import 'widget/base/notification.dart';

// TODO: 实时监测和修改上传的txt和csv文件

Future<void> main(List<String> args) async {
  await AppConfig.init(args);
  // 预览会提前把邻近几张原图解码进缓存；默认 100MB 装不下几张，
  // 刚预加载的马上被挤出去，翻页还是卡。
  PaintingBinding.instance.imageCache.maximumSizeBytes = 512 << 20;
  // SchedulerBinding.instance.addTimingsCallback((List<FrameTiming> timings) {
  //   for (final FrameTiming t in timings) {
  //     final int build = t.buildDuration.inMicroseconds;
  //     final int raster = t.rasterDuration.inMicroseconds;
  //     if (build > 16700 || raster > 16700) {
  //       // 60Hz 预算；120Hz 用 8300
  //       debugPrint('[jank] build=${build / 1000}ms raster=${raster / 1000}ms');
  //     }
  //   }
  // });
  runApp(
    ProviderScope(
      child: EasyLocalization(
        fallbackLocale: LanguageConfig.fallbackLocale,
        startLocale: LanguageConfig.startLocale,
        child: const MyApp(),
      ),
    ),
  );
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
