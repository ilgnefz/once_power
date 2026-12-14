import 'package:material_ui/material_ui.dart';
import 'package:nativeapi/nativeapi.dart' as na;
import 'package:once_power/constant/key.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/constant/text.dart';
import 'package:once_power/service/storage.dart';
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

    final Size defaultSize = Size(AppNumber.width, AppNumber.height);
    final ({Offset position, Size size})? saved = _loadBounds();

    window.title = AppText.appName;
    // 自绘标题栏：系统那一条藏起来，内容铺到最上面。
    window.titleBarStyle = TitleBarStyle.hidden;
    // 最小尺寸按默认尺寸给：再小界面就摆不下了。存过的大小不会小于它。
    window.minimumSize = defaultSize.toNative();

    // 尺寸和位置各受一个开关控制：只开一个时，另一项仍走默认（默认尺寸 / 居中）。
    final Size size =
        StorageService.getBoolDefault(AppKeys.size) && saved != null
        ? saved.size
        : defaultSize;
    window.contentSize = size.toNative();

    final Offset? position = StorageService.getBoolDefault(AppKeys.position)
        ? saved?.position
        : null;
    if (position != null && _onScreen(position, size)) {
      window.position = position.toNative();
    } else {
      // 先定尺寸再居中 —— 居中按当前尺寸算。上次的坐标落在已经拔掉的显示器上
      // 也走这里，不然窗口会开在看不见的地方。
      window.center();
    }

    // 最大化放最后：它盖掉上面算好的尺寸和位置，只留「下次还原到什么大小」。
    if (StorageService.getBoolDefault(AppKeys.maximize)) window.maximize();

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

  /// 关窗前把窗口矩形写进存储，下次启动按开关套用（见 [init]）。
  ///
  /// 最大化 / 最小化 / 全屏时读到的是屏幕区域，不是用户拖出来的那个大小，
  /// 存下去会把「最大化尺寸」当成普通尺寸，下次不开最大化就会铺满屏幕 ——
  /// 所以这几种状态直接跳过，保留上一次的普通尺寸。
  static Future<void> saveBounds() async {
    final Window? window = WindowService.window;
    if (window == null) return;
    // 两个开关都关着就没必要读窗口，也别把旧值刷成新值。
    if (!StorageService.getBoolDefault(AppKeys.size) &&
        !StorageService.getBoolDefault(AppKeys.position)) {
      return;
    }
    if (window.isMaximized || window.isMinimized || window.isFullScreen) return;
    final Offset position = window.position.toOffset();
    final Size size = window.contentSize.toSize();
    if (size.width < 1 || size.height < 1) return;
    await StorageService.setString(
      AppKeys.windowBounds,
      '${position.dx},${position.dy},${size.width},${size.height}',
    );
  }

  /// 读上次存的窗口矩形（`x,y,宽,高`）。没存过、格式坏了都返回 null。
  static ({Offset position, Size size})? _loadBounds() {
    final String? raw = StorageService.getString(AppKeys.windowBounds);
    if (raw == null || raw.isEmpty) return null;
    final List<String> parts = raw.split(',');
    if (parts.length != 4) return null;
    final List<double> values = <double>[];
    for (final String part in parts) {
      final double? value = double.tryParse(part);
      if (value == null) return null;
      values.add(value);
    }
    final Size size = Size(values[2], values[3]);
    if (size.width < 1 || size.height < 1) return null;
    return (position: Offset(values[0], values[1]), size: size);
  }

  /// 这个位置还落在某块屏幕的工作区里吗（能点到标题栏才算）。
  ///
  /// 多显示器拔掉一块、分辨率改小之后，存档里的坐标可能落在不存在的区域；
  /// 那种情况下窗口开出来是「看不见但进程在跑」，改回居中更稳。
  static bool _onScreen(Offset position, Size size) {
    final Rect window = position & size;
    try {
      for (final na.Display display in na.DisplayManager.instance.getAll()) {
        final Rect overlap = window.intersect(display.workArea.toRect());
        if (overlap.width >= 120 && overlap.height >= 40) return true;
      }
    } catch (_) {
      // 拿不到显示器列表（平台不支持）时不拦，按存下来的位置放。
      return true;
    }
    return false;
  }
}
