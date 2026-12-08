#include "flutter_window.h"

#include <flutter/standard_method_codec.h>

#include <optional>

#include "flutter/generated_plugin_registrant.h"

namespace {

// 路径用换行拼接：Windows 路径里不可能有换行，拿它当分隔符不会歧义。
std::vector<std::string> SplitPaths(const std::string& joined) {
  std::vector<std::string> paths;
  size_t start = 0;
  while (start < joined.size()) {
    const size_t end = joined.find('\n', start);
    const size_t stop = end == std::string::npos ? joined.size() : end;
    if (stop > start) {
      paths.push_back(joined.substr(start, stop - start));
    }
    if (end == std::string::npos) {
      break;
    }
    start = end + 1;
  }
  return paths;
}

}  // namespace

void ForwardOpenPaths(HWND window, const std::string& paths) {
  if (paths.empty()) {
    return;
  }
  COPYDATASTRUCT data{};
  data.dwData = kOpenPathsTag;
  data.cbData = static_cast<DWORD>(paths.size());
  data.lpData = const_cast<char*>(paths.data());
  DWORD_PTR copied = 0;
  // 同步发送：对方在消息处理里把数据拷进自己的缓冲区才返回。对方卡住时
  // 不能把新进程一起挂死，3 秒等不到就放弃。
  ::SendMessageTimeout(window, WM_COPYDATA, 0,
                       reinterpret_cast<LPARAM>(&data), SMTO_ABORTIFHUNG, 3000,
                       &copied);
}

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
        : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
    if (!Win32Window::OnCreate()) {
        return false;
    }

    RECT frame = GetClientArea();

    // The size here must match the window dimensions to avoid unnecessary surface
    // creation / destruction in the startup path.
    flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
            frame.right - frame.left, frame.bottom - frame.top, project_);
    // Ensure that basic setup of the controller was successful.
    if (!flutter_controller_->engine() || !flutter_controller_->view()) {
        return false;
    }
    RegisterPlugins(flutter_controller_->engine());

    // 单实例转发：第二个进程的右键路径经 WM_COPYDATA 到这里，再由这条通道
    // 推给 Dart。Dart 挂上回调前到达的路径先攒着，等它 drain 一次取走。
    open_paths_channel_ =
        std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
            flutter_controller_->engine()->messenger(),
            "once_power/open_paths",
            &flutter::StandardMethodCodec::GetInstance());
    open_paths_channel_->SetMethodCallHandler(
        [this](const flutter::MethodCall<flutter::EncodableValue>& call,
               std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                   result) {
          if (call.method_name() != "drain") {
            result->NotImplemented();
            return;
          }
          open_paths_ready_ = true;
          flutter::EncodableList paths;
          paths.reserve(pending_open_paths_.size());
          for (const std::string& path : pending_open_paths_) {
            paths.emplace_back(path);
          }
          pending_open_paths_.clear();
          result->Success(flutter::EncodableValue(paths));
        });

    SetChildContent(flutter_controller_->view()->GetNativeWindow());

    // 这里不再自动 Show：引擎的第一帧可能发生在 Dart 入口执行之前，那时
    // window_manager 还没把尺寸 / 位置设好，窗口就会先在默认位置（左上角）
    // 露一下再被挪到中间。改成由 Dart 首帧后调 WindowService.reveal() 显示。

    // 保证有一帧待渲染：Dart 侧的 endOfFrame 要靠它完成，否则「首帧之后」的
    // 初始化（居中显示、右键路径）会一直等着。
    flutter_controller_->ForceRedraw();

    return true;
}

void FlutterWindow::OnDestroy() {
    open_paths_channel_.reset();

    if (flutter_controller_) {
        flutter_controller_ = nullptr;
    }

    Win32Window::OnDestroy();
}

void FlutterWindow::NotifyOpenPaths(const std::string& joined) {
    std::vector<std::string> paths = SplitPaths(joined);
    if (paths.empty()) {
        return;
    }
    if (!open_paths_ready_) {
        // 窗口先于 Dart 创建：入口还没跑到挂回调那一步，先攒着等它来取。
        pending_open_paths_.insert(pending_open_paths_.end(), paths.begin(),
                                   paths.end());
        return;
    }
    flutter::EncodableList list;
    list.reserve(paths.size());
    for (const std::string& path : paths) {
        list.emplace_back(path);
    }
    open_paths_channel_->InvokeMethod(
            "open", std::make_unique<flutter::EncodableValue>(list));
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
// 先认自己那条：另一个进程启动时把右键路径经 WM_COPYDATA 送过来。
if (message == WM_COPYDATA) {
    const auto* data = reinterpret_cast<const COPYDATASTRUCT*>(lparam);
    if (data != nullptr && data->dwData == kOpenPathsTag &&
        data->lpData != nullptr && data->cbData > 0) {
        NotifyOpenPaths(std::string(static_cast<const char*>(data->lpData),
                                    data->cbData));
        // 只有返回 TRUE，发送方才算送达，不会再去启动一个自己的界面。
        return TRUE;
    }
}

// Give Flutter, including plugins, an opportunity to handle window messages.
if (flutter_controller_) {
std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
if (result) {
return *result;
}
}

switch (message) {
case WM_FONTCHANGE:
flutter_controller_->engine()->ReloadSystemFonts();
break;
}

return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
