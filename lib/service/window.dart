import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/key.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/constant/text.dart';
import 'package:once_power/service/storage.dart';
import 'package:screen_retriever/screen_retriever.dart';
import 'package:window_manager/window_manager.dart';

/// 主窗口的启动配置。
///
/// 走 window_manager 0.5.2 的老 API：`windowManager` 单例 + 一堆异步方法。
/// 0.7 起窗口由原生核心建好、Dart 侧只拿一个同步句柄，那一版在标题栏和缩放上
/// 的行为不如 0.5.x 稳，所以钉在 0.5.2。
class WindowService {
  /// 启动时要最大化，但先不动手（见 [init] 里的说明），等 [reveal] 再叫起来。
  static bool _maximizeOnReveal = false;

  /// 首帧之前：把尺寸、位置、标题栏样式定下来，窗口仍然不显示。
  ///
  /// runner 里故意不调 `Show()`，所以这里设什么都看不见；显示交给 [reveal]。
  static Future<void> init() async {
    await windowManager.ensureInitialized();

    final Size defaultSize = Size(AppNumber.width, AppNumber.height);
    final ({Offset position, Size size})? saved = _loadBounds();

    await windowManager.setTitle(AppText.appName);
    // 自绘标题栏：系统那一条藏起来，内容铺到最上面。只藏标题栏、不调
    // setAsFrameless：后者会把「合成器不管边框」这个标记打开，core 于是关掉
    // DWM 非客户区渲染、改成自己用一个层窗口异步画阴影 —— 拖边缩放时影子跟
    // 不上（还显示上一次的尺寸），激活时也会闪一下经典标题栏。
    await windowManager.setTitleBarStyle(TitleBarStyle.hidden);
    // 最小尺寸按默认尺寸给：再小界面就摆不下了。存过的大小不会小于它。
    await windowManager.setMinimumSize(defaultSize);

    // 尺寸和位置各受一个开关控制：只开一个时，另一项仍走默认（默认尺寸 / 居中）。
    final Size size =
        StorageService.getBoolDefault(AppKeys.size) && saved != null
        ? saved.size
        : defaultSize;
    await windowManager.setSize(size);

    final Offset? position = StorageService.getBoolDefault(AppKeys.position)
        ? saved?.position
        : null;
    if (position != null && await _onScreen(position, size)) {
      await windowManager.setPosition(position);
    } else {
      // 先定尺寸再居中 —— 居中按当前尺寸算。上次的坐标落在已经拔掉的显示器上
      // 也走这里，不然窗口会开在看不见的地方。
      await windowManager.center();
    }

    // 最大化只记下来，不在此时调用：0.5.2 的 maximize 走
    // `WM_SYSCOMMAND / SC_MAXIMIZE`，对隐藏窗口调用会顺手把窗口显示出来，
    // 首帧还没画好，等于先冒一个白窗再补内容。
    _maximizeOnReveal = StorageService.getBoolDefault(AppKeys.maximize);

    // 关窗必须先拦住：0.5.2 的 WM_CLOSE 只有开着 preventClose 才会把窗口留下
    // 并通知 Dart，否则直接销毁进程 —— `closeWindow` 里写几何、补缓存、收日志
    // 那一串异步收尾就来不及跑。真正退出由它最后的 `exit(0)` 完成。
    await windowManager.setPreventClose(true);

    // 无边框 + 阴影在隐藏状态设好：frameless 会触发一次 SWP_FRAMECHANGED，
    // 客户区四边少掉 hidden 样式预留的 8px，等窗口可见后再设就会看到一帧重排。
    //
    // 顺序不能换：setTitleBarStyle 里会把 is_frameless_ 复位；setHasShadow
    // 更是只有 is_frameless_ 为 true 时才生效（否则直接 return）。
    if (Platform.isWindows) {
      await windowManager.setAsFrameless();
      await windowManager.setHasShadow(true);
    }

    // 这里不调 hide()：窗口在 runner 里创建时就不带 WS_VISIBLE，一直藏到
    // [reveal] 被调用。多一次 hide 只会在「谁先显示」上抢时序，表现就是窗口
    // 闪一下又消失，等下一次布局才重新露出来。
  }

  /// 首帧（含图标）光栅化结束之后调用：让窗口露面并聚焦。
  ///
  /// 要最大化就先最大化再显示：SC_MAXIMIZE 是投递到窗口队列的消息，先发出去，
  /// 窗口露出来就是最大化状态，不用先铺开一个小窗口再撑满。
  static Future<void> reveal() async {
    if (_maximizeOnReveal) {
      _maximizeOnReveal = false;
      await windowManager.maximize();
    }
    await windowManager.show();
    await windowManager.focus();
  }

  /// 关窗前把窗口矩形写进存储，下次启动按开关套用（见 [init]）。
  ///
  /// 最大化 / 最小化 / 全屏时读到的是屏幕区域，不是用户拖出来的那个大小，
  /// 存下去会把「最大化尺寸」当成普通尺寸，下次不开最大化就会铺满屏幕 ——
  /// 所以这几种状态直接跳过，保留上一次的普通尺寸。
  static Future<void> saveBounds() async {
    // 两个开关都关着就没必要读窗口，也别把旧值刷成新值。
    if (!StorageService.getBoolDefault(AppKeys.size) &&
        !StorageService.getBoolDefault(AppKeys.position)) {
      return;
    }
    if (await windowManager.isMaximized() ||
        await windowManager.isMinimized() ||
        await windowManager.isFullScreen()) {
      return;
    }
    final Rect bounds = await windowManager.getBounds();
    if (bounds.width < 1 || bounds.height < 1) return;
    await StorageService.setString(
      AppKeys.windowBounds,
      '${bounds.left},${bounds.top},${bounds.width},${bounds.height}',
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
  ///
  /// 显示器列表走 screen_retriever：0.5.2 的 window_manager 自己就带这一家，
  /// 返回的坐标同样是逻辑像素，跟窗口几何同一套单位。
  static Future<bool> _onScreen(Offset position, Size size) async {
    final Rect window = position & size;
    try {
      for (final Display display in await screenRetriever.getAllDisplays()) {
        // visiblePosition / visibleSize 是去掉任务栏之后的工作区；个别平台
        // 拿不到就退回整块屏幕。
        final Rect work =
            (display.visiblePosition ?? Offset.zero) &
            (display.visibleSize ?? display.size);
        final Rect overlap = window.intersect(work);
        if (overlap.width >= 120 && overlap.height >= 40) return true;
      }
    } catch (_) {
      // 拿不到显示器列表（平台不支持）时不拦，按存下来的位置放。
      return true;
    }
    return false;
  }
}
