import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:once_power/core/window.dart';
import 'package:window_manager/window_manager.dart';

class WindowView extends StatefulWidget {
  const WindowView({super.key, required this.child});

  final Widget child;

  @override
  State<WindowView> createState() => _WindowViewState();
}

/// 窗口事件：只关心「用户点了关闭」。
///
/// 0.5.2 的事件走 [WindowListener] 混入（0.7 那套是按句柄 addListener）。关窗
/// 之所以还能异步收尾，是因为 init 里打开了 preventClose：原生侧收到 WM_CLOSE
/// 只通知一声、不销毁窗口，等 [closeWindow] 写完盘再 `exit(0)`。
class _WindowViewState extends State<WindowView> with WindowListener {
  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    super.dispose();
  }

  @override
  void onWindowClose() => unawaited(closeWindow());

  @override
  Widget build(BuildContext context) {
    return DragToResizeArea(child: widget.child);
  }
}
