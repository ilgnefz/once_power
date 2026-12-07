import 'dart:async';
import 'dart:ui' show FrameTiming;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart' show AssetManifest, ByteData, rootBundle;
import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/config/language.dart';
import 'package:once_power/constant/icon.dart';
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

Future<void> main(List<String> args) async {
  await AppConfig.init(args);
  // 预览会提前把邻近几张原图解码进缓存；默认 100MB 装不下几张，
  // 刚预加载的马上被挤出去，翻页还是卡。
  PaintingBinding.instance.imageCache.maximumSizeBytes = 512 << 20;
  await _warmUpIcons();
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

/// 把图标 SVG 提前编译进 `svg.cache`。
///
/// `SvgPicture` 自己也会去读，这里只是提前起跑；缓存命中的那次不会再编译。
/// 图标是矢量图，第一次绘制要在光栅线程上把路径炸成像素，本机要 ~0.5s ——
/// 提前编译好，这一下就并进第一帧，不用先看到空图标再等它们补上来。
Future<void> _warmUpIcons() async {
  final AssetManifest manifest = await AssetManifest.loadFromAssetBundle(
    rootBundle,
  );
  final List<String> icons = manifest
      .listAssets()
      .where(
        (String asset) =>
            asset.startsWith(AppIcons.basePath) && asset.endsWith('.svg'),
      )
      .toList();
  await Future.wait(<Future<void>>[
    for (final String icon in icons)
      SvgAssetLoader(icon)
          .loadBytes(null)
          .then<void>((ByteData _) {})
          .catchError((Object _) {}),
  ]);
}

/// 首帧（含图标）光栅化完之后再显示窗口。
///
/// 窗口本来就要等首帧才显示（`windows/runner/flutter_window.cpp` 不再自己
/// Show），这里等的是「这一帧真的画出来了」：`timings` 是光栅化结束才回报的。
/// 这样窗口出现的第一眼就是完整的界面，而不是先空一下再冒出图标。
Future<void> _revealWindow() async {
  final Completer<void> painted = Completer<void>();
  void onTimings(List<FrameTiming> timings) {
    if (!painted.isCompleted) painted.complete();
  }

  SchedulerBinding.instance.addTimingsCallback(onTimings);
  // 兜个底：万一帧没回报，也别让窗口一直不出来。
  await painted.future.timeout(const Duration(seconds: 3), onTimeout: () {});
  SchedulerBinding.instance.removeTimingsCallback(onTimings);
  await WindowService.show();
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
