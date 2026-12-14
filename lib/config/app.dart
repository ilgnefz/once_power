import 'package:fvp/fvp.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/config/language.dart';
import 'package:once_power/constant/key.dart';
import 'package:once_power/core/app_log.dart';
import 'package:once_power/core/video_session.dart';
import 'package:once_power/service/notification.dart';
import 'package:once_power/service/package.dart';
import 'package:once_power/service/storage.dart';
import 'package:once_power/service/window.dart';
import 'package:once_power/src/rust/frb_generated.dart';

class AppConfig {
  /// 首帧之前必须做完的事：绑定、异常处理、Rust、存储、语言、窗口参数。
  ///
  /// 这里每多一个 await，首帧就晚一点 —— 窗口要等首帧画出来才显示
  /// （runner 自己会 show），所以插件类的初始化一律放到 [initDeferred]。
  static Future<void> init(List<String> args) async {
    WidgetsFlutterBinding.ensureInitialized();
    // 先挂异常处理：这之后到 Rust 就绪之间抛的错，会被 AppLog 攒在内存里，
    // 等 attach 之后补写进日志文件。
    _installErrorHandlers();
    // 桌面端用 fvp 的解码器：官方 video_player 在 Windows 上缺编码器，
    // 视频缩略图和预览都依赖它。只接管桌面平台，移动端仍走官方实现。
    // 只是登记实现，不加载解码器，代价可忽略。
    registerWith(
      options: {
        'platforms': ['windows', 'macos', 'linux'],
      },
    );
    // hot restart 不走 State.dispose，上一次 isolate 里的预览播放器还留在原生
    // 侧按纹理登记着；新的一轮从这里把它们释放掉，免得视频在后台继续响。
    // 正常启动时临时目录里没有本进程的记录，只是一次目录列举。
    await releaseStaleVideoPlayers();
    await RustLib.init();
    AppLog.attach();
    await StorageService.init();
    // 「保存」关着就当没记性：设置里的偏好留着，其余（上次的扫描目录、分组、
    // 改名规则、整理目标、查询缓存）每次启动都从默认值开始。
    await _resetUnlessSaved();
    await LanguageConfig.init();
    // 设尺寸 / 位置 / 最大化 / 标题栏：开了「记住窗口大小 / 位置」就套用上次
    // 关窗时的矩形。不 show：窗口由 runner 在首帧画完后显示，提前 show 会先
    // 冒出一个空白窗口，再等组件和图标画上来。
    WindowService.init();
  }

  /// 首帧之后再做的初始化。
  ///
  /// 这两个都要走插件通道：`PackageInfo.fromPlatform()` 读 exe 的版本资源，
  /// 系统通知要在注册表里写 AUMID、注册 COM 激活回调。放在首帧前就是拿它们
  /// 换启动那一秒 —— 而版本号只有日志用，通知也只有任务收尾才用。
  ///
  /// 右键菜单不在这里同步：菜单标题要跟着当前语言，而这里没有 BuildContext，
  /// 由 `main.dart` 的 `_StartupGate` 在 MyApp 建好之后处理。
  static Future<void> initDeferred() async {
    await PackageService.init();
    await NotificationService.init();
    // 一条会话边界：出问题时能知道这份日志对应哪个版本、哪次启动。
    // 这次运行一切正常的话，退出时它会连整个文件一起被删掉（见 AppLog.finish）。
    AppLog.info('App start, version ${PackageService.getVersion()}');
  }

  /// 「保存」开 = 记住上次的工作状态；关（默认）就只留设置项。
  ///
  /// 旧版 `saveOrNo()` 是列一份要清的会话键，这里反过来列白名单（见
  /// [AppKeys.settingKeys]）：存档里的会话键比设置项多得多，漏一个就等于
  /// 把上次的东西带进下一次，白名单漏一个只是丢一项偏好。
  static Future<void> _resetUnlessSaved() async {
    if (StorageService.getBoolDefault(AppKeys.save)) return;
    await StorageService.removeAllExcept(AppKeys.settingKeys);
  }

  /// Dart 侧的未捕获异常全部进诊断日志（真正写文件的是 Rust）。
  static void _installErrorHandlers() {
    FlutterError.onError = (FlutterErrorDetails details) {
      AppLog.error(details.exception, details.stack);
      // 保留框架默认的处理：开发期照旧红屏 / 打控制台，别把报错吞掉。
      FlutterError.presentError(details);
    };
    // Zone 之外的异步错误（没有 await 的 Future、平台回调里抛的）走这里。
    WidgetsBinding.instance.platformDispatcher.onError =
        (Object error, StackTrace stack) {
          AppLog.error(error, stack);
          return true;
        };
  }
}
