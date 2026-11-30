import 'package:fvp/fvp.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/config/language.dart';
import 'package:once_power/service/package.dart';
import 'package:once_power/service/storage.dart';
import 'package:once_power/service/window.dart';
import 'package:once_power/src/rust/frb_generated.dart';

class AppConfig {
  static Future<void> init(List<String> args) async {
    WidgetsFlutterBinding.ensureInitialized();
    // 桌面端用 fvp 的解码器：官方 video_player 在 Windows 上缺编码器，
    // 视频缩略图和预览都依赖它。只接管桌面平台，移动端仍走官方实现。
    registerWith(options: {'platforms': ['windows', 'macos', 'linux']});
    await RustLib.init();
    await StorageService.init();
    await LanguageConfig.init();
    await PackageService.init();
    await WindowService.init();
  }
}
