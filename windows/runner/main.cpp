#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include <string>
#include <vector>

#include "flutter_window.h"
#include "utils.h"

namespace {

// 单实例用的命名互斥量。用 Local\ 前缀：同一登录会话内生效，不需要管理员。
const wchar_t kInstanceMutexName[] = L"Local\\OncePower.SingleInstance";

// 等旧实例把窗口建出来最多等多久。启动要等 Rust 库和语言包，进程起来之后
// 窗口还要过一会儿才创建，这段时间里 FindWindow 一定找不到。
constexpr DWORD kFindWindowTimeoutMs = 15000;

// 把命令行里的路径用换行拼成一串交给旧实例；Windows 路径不含换行，
// 分隔符不会和路径本身撞上。
std::string JoinPaths(const std::vector<std::string>& paths) {
  std::string joined;
  for (const std::string& path : paths) {
    if (!joined.empty()) {
      joined.push_back('\n');
    }
    joined.append(path);
  }
  return joined;
}

HWND FindMainWindow() {
  return ::FindWindow(L"FLUTTER_RUNNER_WIN32_WINDOW", L"OncePower");
}

HWND WaitForMainWindow(DWORD timeout_ms) {
  constexpr DWORD kStepMs = 100;
  for (DWORD waited = 0;; waited += kStepMs) {
    HWND hwnd = FindMainWindow();
    if (hwnd != nullptr || waited >= timeout_ms) {
      return hwnd;
    }
    ::Sleep(kStepMs);
  }
}

}  // namespace

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {

  // 免安装版没有安装器保证单实例：右键菜单每点一次都会拉起一个新进程。
  // 不能只看 FindWindow —— 刚启动的那几秒窗口还没创建，会被误判成「没在运行」，
  // 用户连点两下就会出现两个窗口抢同一份设置。互斥量是进程级的，能立刻分辨。
  // 句柄故意不关：进程退出时系统自动释放，这也是「实例还在」的凭据。
  HANDLE instance_mutex = ::CreateMutexW(nullptr, FALSE, kInstanceMutexName);
  if (instance_mutex != nullptr && ::GetLastError() == ERROR_ALREADY_EXISTS) {
    HWND hwnd = WaitForMainWindow(kFindWindowTimeoutMs);
    if (hwnd != nullptr) {
      // 这次命令行里的 %1 / %V 已由 Explorer 展开，直接转交给旧实例。
      ForwardOpenPaths(hwnd, JoinPaths(GetCommandLineArguments()));
      ::ShowWindow(hwnd, SW_NORMAL);
      ::SetForegroundWindow(hwnd);
    }
    // 旧实例迟迟没有窗口：这次宁可什么都不做，也不开第二个窗口。
    return EXIT_SUCCESS;
  }

  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  if (!window.Create(L"OncePower", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}