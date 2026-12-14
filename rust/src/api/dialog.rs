//! 系统文件 / 文件夹选择框。
//!
//! 三个平台都走 rfd 的原生对话框：Windows 是 `IFileOpenDialog`（和资源管理器
//! 同款），macOS 是 `NSOpenPanel` / `NSSavePanel`，Linux 是 XDG 桌面门户
//! （D-Bus，可以从 FRB 的工作线程调用；不用 GTK 后端是因为 GTK 只能在主线程碰）。
//!
//! 平台差异只有一处：Windows 会把对话框绑到当前前台窗口，避免弹窗跑到应用后面。
//!
//! 这是暂时方案：等 `file_picker` 跟上游 `cross_file` 对齐后换回去。

/// 统一的对话框构造：`extensions` 非空时加一层后缀过滤（不带点）。
#[flutter_rust_bridge::frb(ignore)]
fn base_dialog(extensions: &[String]) -> rfd::FileDialog {
    let dialog = rfd::FileDialog::new();
    if extensions.is_empty() {
        return dialog;
    }
    let filters: Vec<&str> = extensions.iter().map(String::as_str).collect();
    dialog.add_filter("Files", &filters)
}

#[flutter_rust_bridge::frb(ignore)]
fn path_string(path: std::path::PathBuf) -> String {
    path.to_string_lossy().into_owned()
}

/// 让用户选一个文件夹，取消时返回 None。
pub fn pick_folder() -> Option<String> {
    platform_dialog::pick_folder()
}

/// 让用户选一个文件，取消时返回 None。
///
/// [extensions] 是允许的后缀（不带点），空列表表示不限格式。
pub fn pick_file(extensions: Vec<String>) -> Option<String> {
    platform_dialog::pick_file(extensions)
}

/// 让用户选多个文件（不限格式），取消时返回空列表。
pub fn pick_files() -> Vec<String> {
    platform_dialog::pick_files()
}

/// 另存为对话框：让用户选保存路径，取消时返回 None。
///
/// [default_name] 是预填的文件名（不含扩展名时也照填，用户可以改）；
/// [extensions] 是文件类型过滤（不带点），rfd 会自动补 `*.txt` 之类的掩码。
pub fn save_file(default_name: String, extensions: Vec<String>) -> Option<String> {
    platform_dialog::save_file(&default_name, extensions)
}

#[flutter_rust_bridge::frb(ignore)]
mod platform_dialog {
    /// 给 rfd 用的父窗口：只要拿到 HWND，弹窗期间窗口由系统持有。
    #[cfg(target_os = "windows")]
    mod parent {
        use std::num::NonZeroIsize;

        use raw_window_handle::{
            DisplayHandle, HandleError, HasDisplayHandle, HasWindowHandle, RawDisplayHandle,
            RawWindowHandle, Win32WindowHandle, WindowHandle, WindowsDisplayHandle,
        };

        pub struct ParentWindow(isize);

        impl ParentWindow {
            pub fn foreground() -> Option<Self> {
                let hwnd = unsafe {
                    windows_sys::Win32::UI::WindowsAndMessaging::GetForegroundWindow()
                };
                Some(Self(NonZeroIsize::new(hwnd as isize)?.get()))
            }
        }

        impl HasWindowHandle for ParentWindow {
            fn window_handle(&self) -> Result<WindowHandle<'_>, HandleError> {
                let hwnd = NonZeroIsize::new(self.0).ok_or(HandleError::Unavailable)?;
                // SAFETY: hwnd 来自 GetForegroundWindow，弹窗期间窗口有效。
                Ok(unsafe {
                    WindowHandle::borrow_raw(RawWindowHandle::Win32(Win32WindowHandle::new(hwnd)))
                })
            }
        }

        impl HasDisplayHandle for ParentWindow {
            fn display_handle(&self) -> Result<DisplayHandle<'_>, HandleError> {
                // Windows 上没有「显示器句柄」这一说，rfd 只取窗口句柄。
                // SAFETY: borrowed handle 不会在调用期间失效。
                Ok(unsafe {
                    DisplayHandle::borrow_raw(RawDisplayHandle::Windows(
                        WindowsDisplayHandle::new(),
                    ))
                })
            }
        }
    }

    /// Windows 绑前台窗口；macOS / Linux 由系统自己处理窗口层级。
    #[cfg(target_os = "windows")]
    fn attach_parent(dialog: rfd::FileDialog) -> rfd::FileDialog {
        match parent::ParentWindow::foreground() {
            Some(window) => dialog.set_parent(&window),
            None => dialog,
        }
    }

    #[cfg(not(target_os = "windows"))]
    fn attach_parent(dialog: rfd::FileDialog) -> rfd::FileDialog {
        dialog
    }

    fn dialog(extensions: &[String]) -> rfd::FileDialog {
        attach_parent(super::base_dialog(extensions))
    }

    pub fn pick_folder() -> Option<String> {
        // 取消是 None，交给调用方保持原值。
        dialog(&[]).pick_folder().map(super::path_string)
    }

    pub fn pick_file(extensions: Vec<String>) -> Option<String> {
        dialog(&extensions).pick_file().map(super::path_string)
    }

    pub fn pick_files() -> Vec<String> {
        dialog(&[])
            .pick_files()
            .map(|paths| paths.into_iter().map(super::path_string).collect())
            .unwrap_or_default()
    }

    pub fn save_file(default_name: &str, extensions: Vec<String>) -> Option<String> {
        let mut picker = dialog(&extensions);
        if !default_name.is_empty() {
            picker = picker.set_file_name(default_name);
        }
        picker.save_file().map(super::path_string)
    }
}
