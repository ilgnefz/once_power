import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/constant/text.dart';
import 'package:window_manager/window_manager.dart';

/// 主窗口的启动配置。
///
/// window_manager 0.7 起窗口由原生核心建好，这边只拿一个 `Window` 句柄；
/// 0.5.x 的 `windowManager` / `WindowOptions` / `waitUntilReadyToShow` 搬去了
/// `legacy.dart`，这里走原生 API，调用也全是同步的。
class WindowService {
  /// 当前（主）窗口；原生窗口还没建好时为 null。
  ///
  /// 每次拿到的是新句柄对象，但指向同一个原生窗口。要「加监听再摘监听」
  /// 这种成对操作，自己存住同一个实例（见 `view/window.dart`）。
  static Window? get window => WindowManager.instance.getCurrent();

  static void init() {
    final Window? window = WindowService.window;
    if (window == null) return;

    final Size size = Size(AppNumber.width, AppNumber.height);
    window.title = AppText.appName;
    // 自绘标题栏：系统那一条藏起来，内容铺到最上面。
    window.titleBarStyle = TitleBarStyle.hidden;
    window.contentSize = size.toNative();
    window.minimumSize = size.toNative();
    // 先定尺寸再居中 —— 居中按当前尺寸算。
    window.center();
    // 阴影只在 Windows / Linux 上要；macOS 留系统交通灯那一套。
    //
    // 不能同时调 setFrameless(true)：那会把「合成器不管边框」这个标记打开，
    // core 于是关掉 DWM 非客户区渲染、改成自己用一个层窗口异步画阴影 ——
    // 拖边缩放时影子跟不上（还显示上一次的尺寸），激活时也会闪一下经典
    // 标题栏。这里只藏标题栏、把阴影留给 DWM：阴影跟手，代价是左右 / 下边
    // 留一条合成器画的 sizing frame（上边由 WM_NCCALCSIZE 让给内容）。
    // if (!Platform.isMacOS) {
    //   window.setFrameless(true);
    //   window.hasShadow = true;
    // }
    // 这里不调 hide()：窗口在 runner 里创建时就不带 WS_VISIBLE，一直藏到
    // [reveal] 被调用。多一次 hide 只会在「谁先显示」上抢时序，表现就是窗口
    // 闪一下又消失，等下一次布局才重新露出来。
  }

  /// 首帧（含图标）光栅化结束之后调用：让窗口露面并聚焦。
  ///
  /// 显示走窗口自己的线程，几个平台都不需要额外写原生代码。
  static void reveal() {
    final Window? window = WindowService.window;
    if (window == null) return;
    window.show();
    window.focus();
  }
}
