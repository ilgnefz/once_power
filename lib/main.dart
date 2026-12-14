import 'dart:async';
import 'dart:io';
import 'dart:ui' show FrameTiming;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/config/language.dart';
import 'package:once_power/constant/key.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/text.dart';
import 'package:once_power/core/upload.dart';
import 'package:once_power/enmu/app.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/service/registry.dart';
import 'package:once_power/service/storage.dart';
import 'package:once_power/service/window.dart';
import 'package:once_power/view/home.dart';

import 'config/app.dart';
import 'config/theme/theme.dart';
import 'model/appearance.dart';
import 'provider/value.dart';
import 'widget/base/notification.dart';

// TODO: 通过系统右键菜单启动有异常
// TODO: 测试整理大文件

Future<void> main(List<String> args) async {
  await AppConfig.init(args);
  // 预览会提前把邻近几张原图解码进缓存；默认 100MB 装不下几张，
  // 刚预加载的马上被挤出去，翻页还是卡。
  PaintingBinding.instance.imageCache.maximumSizeBytes = 512 << 20;
  // 右键菜单送来的路径要在 WidgetRef 之外交给扫描，自己建容器，
  // 同一份喂给 ProviderScope（Uncontrolled 版本接受外部容器）。
  final ProviderContainer container = ProviderContainer();
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: EasyLocalization(
        fallbackLocale: LanguageConfig.fallbackLocale,
        startLocale: LanguageConfig.startLocale,
        child: const MyApp(),
      ),
    ),
  );
  // fileListProvider 是 autoDispose 的：首帧之前界面还没订阅它，扫描结果写进去
  // 会立刻随 provider 一起被回收（右键路径就白读了）。挂一个空监听把它钉住，
  // 冷启动和转发进来的路径都不会丢。
  container.listen(fileListProvider, (previous, next) {});
  // 等首帧再开始扫描：这时通知卡、列表都已经就位，能直接看到读取进度。
  final Future<void> firstFrame = WidgetsBinding.instance.endOfFrame;
  // 首帧之后的收尾初始化：版本号、系统通知、右键菜单的注册 / 反注册。
  // 这一步原来挂在 _revealWindow 里，窗口改由 runner 显示后就断了——
  // 结果是 exe 换过位置（或 Debug / Release 换着跑）之后，注册表里的 command
  // 还指着旧路径，右键点开的是老程序，看起来就是「没读取文件」。
  unawaited(firstFrame.then((_) => AppConfig.initDeferred()));
  // 冷启动：右键菜单直接把路径作为命令行参数传进来。
  if (args.isNotEmpty) {
    unawaited(firstFrame.then((_) => openPathsFromArgs(container, args)));
  }
  // 软件已开着：第二个进程的路径由原生侧经 WM_COPYDATA 转过来。
  unawaited(_listenOpenPaths(container, firstFrame));
}

/// 原生侧转来的右键路径（见 `windows/runner/main.cpp` 的单实例转发）。
const MethodChannel _openPathsChannel = MethodChannel('once_power/open_paths');

Future<void> _listenOpenPaths(
  ProviderContainer container,
  Future<void> firstFrame,
) async {
  Future<void> open(Object? arguments) async {
    final List<Object?> raw = arguments as List<Object?>? ?? const <Object?>[];
    final List<String> paths = raw.whereType<String>().toList();
    if (paths.isEmpty) return;
    await firstFrame;
    await openPathsFromArgs(container, paths);
  }

  // 先挂回调再 drain：两者之间到达的推送不会丢，攒下的路径也不会被重复处理
  // （原生侧在 drain 应答时就把缓冲区清空了）。
  _openPathsChannel.setMethodCallHandler((MethodCall call) async {
    if (call.method == 'open') await open(call.arguments);
  });
  await open(await _openPathsChannel.invokeMethod<List<Object?>>('drain'));
}

/// 首帧之后的启动收尾：同步系统右键菜单，再让窗口露面。
///
/// 两件事都得等到这里：右键菜单的标题要跟着当前语言，必须等 EasyLocalization
/// 把语言包装好（也就是 MyApp 被建出来）；窗口要等这一帧真正上屏，post-frame
/// 只代表帧已提交，`FrameTiming` 才是光栅化完成。
class _StartupGate extends StatefulWidget {
  const _StartupGate({required this.child});

  final Widget child;

  @override
  State<_StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<_StartupGate> {
  bool _revealed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // 免安装版 exe 挪过位置后，注册表里的 command 还是旧路径；开关开着就
      // 每次启动重写一遍（顺带把标题刷成当前语言），关着就确保清掉，防止
      // 上次没删干净留下死菜单。资源管理器菜单只有 Windows 有，其它平台跳过。
      if (Platform.isWindows) {
        if (StorageService.getBoolDefault(AppKeys.contextMenu)) {
          AppRegistry.register(title: context.tr(AppL10n.addToApp));
        } else {
          AppRegistry.unregister();
        }
      }
      SchedulerBinding.instance.addTimingsCallback(_onTimings);
      // 兜底：万一这帧的 timing 没回报，也别让窗口一直不出来。
      Timer(const Duration(milliseconds: 1500), _reveal);
    });
  }

  void _onTimings(List<FrameTiming> timings) => _reveal();

  void _reveal() {
    if (_revealed) return;
    _revealed = true;
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    WindowService.reveal();
  }

  @override
  Widget build(BuildContext context) => widget.child;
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
      home: const _StartupGate(child: HomeView()),
    );
  }
}
