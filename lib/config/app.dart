import 'package:fvp/fvp.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/config/language.dart';
import 'package:once_power/core/app_log.dart';
import 'package:once_power/core/video_session.dart';
import 'package:once_power/service/package.dart';
import 'package:once_power/service/storage.dart';
import 'package:once_power/service/window.dart';
import 'package:once_power/src/rust/frb_generated.dart';

class AppConfig {
  static Future<void> init(List<String> args) async {
    WidgetsFlutterBinding.ensureInitialized();
    // 先挂异常处理：这之后到 Rust 就绪之间抛的错，会被 AppLog 攒在内存里，
    // 等 attach 之后补写进日志文件。
    _installErrorHandlers();
    // 桌面端用 fvp 的解码器：官方 video_player 在 Windows 上缺编码器，
    // 视频缩略图和预览都依赖它。只接管桌面平台，移动端仍走官方实现。
    registerWith(
      options: {
        'platforms': ['windows', 'macos', 'linux'],
      },
    );
    // hot restart 不走 State.dispose，上一次 isolate 里的预览播放器还留在原生
    // 侧按纹理登记着；新的一轮从这里把它们释放掉，免得视频在后台继续响。
    await releaseStaleVideoPlayers();
    await RustLib.init();
    AppLog.attach();
    await StorageService.init();
    await LanguageConfig.init();
    await PackageService.init();
    await WindowService.init();
    // 一条会话边界：出问题时能知道这份日志对应哪个版本、哪次启动。
    // 这次运行一切正常的话，退出时它会连整个文件一起被删掉（见 AppLog.finish）。
    AppLog.info('App start, version ${PackageService.getVersion()}');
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
