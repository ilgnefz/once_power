#ifndef RUNNER_FLUTTER_WINDOW_H_
#define RUNNER_FLUTTER_WINDOW_H_

#include <flutter/dart_project.h>
#include <flutter/encodable_value.h>
#include <flutter/flutter_view_controller.h>
#include <flutter/method_channel.h>

#include <memory>
#include <string>
#include <vector>

#include "win32_window.h"

// 第二个进程把右键菜单带来的路径转给已运行实例时，用这个值区分自己的
// WM_COPYDATA（dwData 由发送方自定义，不认这个标记的消息照旧往下传）。
constexpr DWORD kOpenPathsTag = 0x4F504154;  // 'OPAT'

// 把换行分隔的 UTF-8 路径发给 |window|，同步等对方拷走数据。
// 路径为空、或对方在超时内没响应时什么都不做 —— 调用方除了退出也做不了别的。
void ForwardOpenPaths(HWND window, const std::string& paths);

// A window that does nothing but host a Flutter view.
class FlutterWindow : public Win32Window {
 public:
  // Creates a new FlutterWindow hosting a Flutter view running |project|.
  explicit FlutterWindow(const flutter::DartProject& project);
  virtual ~FlutterWindow();

 protected:
  // Win32Window:
  bool OnCreate() override;
  void OnDestroy() override;
  LRESULT MessageHandler(HWND window, UINT const message, WPARAM const wparam,
                         LPARAM const lparam) noexcept override;

 private:
  // 把原生收到的路径推给 Dart；Dart 还没挂回调就先攒着。
  void NotifyOpenPaths(const std::string& joined);

  // The project to run.
  flutter::DartProject project_;

  // The Flutter instance hosted by this window.
  std::unique_ptr<flutter::FlutterViewController> flutter_controller_;

  // 往 Dart 推右键路径用的通道。
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>>
      open_paths_channel_;

  // Dart 的入口还没跑到挂回调那一步时，路径先存在这里等它来 drain。
  std::vector<std::string> pending_open_paths_;
  bool open_paths_ready_ = false;
};

#endif  // RUNNER_FLUTTER_WINDOW_H_
