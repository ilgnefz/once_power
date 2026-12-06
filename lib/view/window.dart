import 'package:material_ui/material_ui.dart';
import 'package:once_power/core/window.dart';
import 'package:once_power/service/window.dart';
import 'package:window_manager/window_manager.dart';

class WindowView extends StatefulWidget {
  const WindowView({super.key, required this.child});

  final Widget child;

  @override
  State<WindowView> createState() => _WindowViewState();
}

class _WindowViewState extends State<WindowView> {
  /// 存住加监听时那个句柄：`WindowService.window` 每次给的是新对象，
  /// 换成另一个对象去 `removeListener` 是摘不掉的。
  Window? _window;
  ListenerId? _listener;

  @override
  void initState() {
    super.initState();
    final Window? window = WindowService.window;
    _window = window;
    // 关窗：原生会等这个回调（包括异步部分）走完再落地，所以退出前的缓存
    // 补写和日志收尾都能写完 —— 旧版是靠 setPreventClose(true) 拖到
    // destroy 才关，新 API 不再需要。
    _listener = window?.addListener((WindowEvent event) async {
      if (event is WindowCloseRequestedEvent) await closeWindow();
    });
  }

  @override
  void dispose() {
    final ListenerId? listener = _listener;
    if (listener != null) _window?.removeListener(listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DragToResizeArea(child: widget.child);
  }
}
