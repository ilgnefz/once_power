//! 系统文件 / 文件夹选择框。
//!
//! Windows 直接走 rfd（`IFileOpenDialog`，和资源管理器同款对话框），父窗口取
//! 当前前台窗口，避免弹窗跑到应用后面。其他平台返回空值，由 Dart 侧兜底或
//! 直接不提供（见 `lib/core/folder_picker.dart`、`lib/core/file_dialog.dart`）。
//!
//! 这是暂时方案：等 `file_picker` 跟上游 `cross_file` 对齐后换回去。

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
#[cfg(target_os = "windows")]
mod platform_dialog {
    use std::num::NonZeroIsize;

    use raw_window_handle::{
        DisplayHandle, HandleError, HasDisplayHandle, HasWindowHandle, RawDisplayHandle,
        RawWindowHandle, Win32WindowHandle, WindowHandle, WindowsDisplayHandle,
    };

    /// 给 rfd 用的父窗口：只要拿到 HWND，调用期间由系统持有。
    struct ParentWindow(isize);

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
            // Windows 上没有"显示器句柄"这一说，rfd 只取窗口句柄。
            // SAFETY: borrowed handle 不会在调用期间失效。
            Ok(unsafe {
                DisplayHandle::borrow_raw(RawDisplayHandle::Windows(WindowsDisplayHandle::new()))
            })
        }
    }

    /// 统一的对话框构造：绑定前台窗口，[extensions] 非空时加一层后缀过滤。
    fn dialog(extensions: &[String]) -> rfd::FileDialog {
        let hwnd = unsafe { windows_sys::Win32::UI::WindowsAndMessaging::GetForegroundWindow() };
        let mut dialog = rfd::FileDialog::new();
        if !hwnd.is_null() {
            dialog = dialog.set_parent(&ParentWindow(hwnd as isize));
        }
        if !extensions.is_empty() {
            let filters: Vec<&str> = extensions.iter().map(String::as_str).collect();
            dialog = dialog.add_filter("Files", &filters);
        }
        dialog
    }

    pub fn pick_folder() -> Option<String> {
        // 取消是 None，交给调用方保持原值。
        dialog(&[]).pick_folder().map(path_string)
    }

    pub fn pick_file(extensions: Vec<String>) -> Option<String> {
        dialog(&extensions).pick_file().map(path_string)
    }

    pub fn pick_files() -> Vec<String> {
        dialog(&[])
            .pick_files()
            .map(|paths| paths.into_iter().map(path_string).collect())
            .unwrap_or_default()
    }

    pub fn save_file(default_name: &str, extensions: Vec<String>) -> Option<String> {
        let mut picker = dialog(&extensions);
        if !default_name.is_empty() {
            picker = picker.set_file_name(default_name);
        }
        picker.save_file().map(path_string)
    }

    fn path_string(path: std::path::PathBuf) -> String {
        path.to_string_lossy().into_owned()
    }
}

#[flutter_rust_bridge::frb(ignore)]
#[cfg(not(target_os = "windows"))]
mod platform_dialog {
    pub fn pick_folder() -> Option<String> {
        None
    }

    pub fn pick_file(_extensions: Vec<String>) -> Option<String> {
        None
    }

    pub fn pick_files() -> Vec<String> {
        Vec::new()
    }

    pub fn save_file(_default_name: &str, _extensions: Vec<String>) -> Option<String> {
        None
    }
}
