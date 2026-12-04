use std::{
    fs::FileTimes,
    time::{Duration, SystemTime, UNIX_EPOCH},
};

use trash;
use uuid::Uuid;
use zhconv::zhconv;

#[flutter_rust_bridge::frb(sync)] // Synchronous mode for simplicity of the demo
pub fn greet(name: String) -> String {
    format!("Hello, {name}!")
}

#[flutter_rust_bridge::frb(sync)]
pub fn generate_id() -> String {
    Uuid::new_v4().to_string()
}

#[flutter_rust_bridge::frb(init)]
pub fn init_app() {
    // Default utilities - feel free to customize
    flutter_rust_bridge::setup_default_user_utils();
    // Rust 侧 panic 的调用栈 Dart 看不到，只有这里能落进日志文件。
    crate::api::log::install_panic_hook();
}

/// 设置文件创建时间（Unix 秒）。
///
/// 只有 Windows 和 macOS 提供了写创建时间的系统接口：Windows 用
/// `SetFileTime`（换成 filetime_creation），macOS 用 `setattrlist` 的
/// `ATTR_CMN_CRTIME`；Linux 内核只暴露读（statx btime），写不了。
#[flutter_rust_bridge::frb(sync)]
pub fn set_ctime(file_path: String, time: i64) -> Result<(), String> {
    platform_ctime::set_ctime(&file_path, time).map_err(|e| e.to_string())
}

#[flutter_rust_bridge::frb(ignore)]
#[cfg(windows)]
mod platform_ctime {
    use filetime_creation::{set_file_ctime, FileTime};

    pub fn set_ctime(path: &str, time: i64) -> std::io::Result<()> {
        set_file_ctime(path, FileTime::from_unix_time(time, 0))
    }
}

#[flutter_rust_bridge::frb(ignore)]
#[cfg(target_os = "macos")]
mod platform_ctime {
    use std::{ffi::CString, os::raw::c_void};

    pub fn set_ctime(path: &str, time: i64) -> std::io::Result<()> {
        let c_path = CString::new(path).map_err(|_| {
            std::io::Error::new(std::io::ErrorKind::InvalidInput, "path contains NUL")
        })?;
        // attrlist 的 commonattr 只要位，缓冲区放一个 timespec，
        // 内核把它写进文件的 crtime 字段。
        let mut attr = libc::attrlist {
            bitmapcount: libc::ATTR_BIT_MAP_COUNT,
            reserved: 0,
            commonattr: libc::ATTR_CMN_CRTIME,
            volattr: 0,
            dirattr: 0,
            fileattr: 0,
            forkattr: 0,
        };
        let mut ts = libc::timespec {
            tv_sec: time as libc::time_t,
            tv_nsec: 0,
        };
        let ret = unsafe {
            libc::setattrlist(
                c_path.as_ptr(),
                &mut attr as *mut libc::attrlist as *mut c_void,
                &mut ts as *mut libc::timespec as *mut c_void,
                std::mem::size_of::<libc::timespec>(),
                0,
            )
        };
        if ret == 0 {
            Ok(())
        } else {
            Err(std::io::Error::last_os_error())
        }
    }
}

#[flutter_rust_bridge::frb(ignore)]
#[cfg(not(any(windows, target_os = "macos")))]
mod platform_ctime {
    pub fn set_ctime(_path: &str, _time: i64) -> std::io::Result<()> {
        Err(std::io::Error::new(
            std::io::ErrorKind::Unsupported,
            "Platform unsupported",
        ))
    }
}

fn to_system_time(secs: i64) -> SystemTime {
    if secs >= 0 {
        UNIX_EPOCH + Duration::from_secs(secs as u64)
    } else {
        UNIX_EPOCH - Duration::from_secs(secs.unsigned_abs())
    }
}

#[flutter_rust_bridge::frb(sync)]
pub fn set_mtime(file_path: String, time: i64) -> Result<(), String> {
    let times = FileTimes::new().set_modified(to_system_time(time));
    std::fs::set_times(&file_path, times).map_err(|e| e.to_string())
}

#[flutter_rust_bridge::frb(sync)]
pub fn set_atime(file_path: String, time: i64) -> Result<(), String> {
    let times = FileTimes::new().set_accessed(to_system_time(time));
    std::fs::set_times(&file_path, times).map_err(|e| e.to_string())
}

#[flutter_rust_bridge::frb(sync)]
pub fn simplified_to_traditional(text: String) -> String {
    zhconv(&text, "zh-Hant".parse().unwrap())
}

#[flutter_rust_bridge::frb(sync)]
pub fn traditional_to_simplified(text: String) -> String {
    zhconv(&text, "zh-Hans".parse().unwrap())
}

#[flutter_rust_bridge::frb]
pub async fn delete_to_trash(file_path: String) -> Option<String> {
    trash::delete(&file_path).map_err(|e| e.to_string()).err()
}

#[flutter_rust_bridge::frb]
pub async fn delete_all_to_trash(file_paths: Vec<String>) -> Option<String> {
    trash::delete_all(&file_paths)
        .map_err(|e| e.to_string())
        .err()
}
