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
import 'service/notification.dart';

// TODO: 使用系统字体
// TODO: 视频可以截取某个帧作为封面（自动检测是否是同一个封面）
// TODO: 视频自定义截取封面时间
// TODO: 任务完成检测是否在前台来决定是否发送系统通知
// TODO: 设置界面显示所有记录和清理记录功能
// TODO: 实时监测和修改上传的txt和csv文件
// TODO:设置新增文件在前面还是后面
// TODO:预览音频和电子书
// TODO:灰色文字主题
// TODO:添加关闭高级弹窗透明度变化的开关
// TODO:添加自定义打开时选择功能的选项
// TODO: 统计重命名文件个数和次数
// TODO: 让用户自己决定是否扫描lnk文件
// TODO: 保留模式匹配和修改同时输入有bug
// TODO: 正则捕获组的功能
// TODO: 日期命名格式
// TODO: 高级模式关闭透明度使用主题色高亮
// TODO: 高级模式左侧右键菜单
// TODO: 不同功能显示不同右键菜单
// TODO: 右键菜单分类
// TODO: TV mode选中再次点击不会取消状态
// TODO: 整理模式更新文件夹
// TODO: 提示只有剧集电影番剧可以自动匹配

Future<void> main(List<String> args) async {
  await AppConfig.init(args);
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
          NotificationService(child: child ?? const SizedBox.shrink()),
      home: const HomeView(),
    );
  }
}
