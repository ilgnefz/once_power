use std::fs::{create_dir_all, read_dir, remove_file, OpenOptions};
use std::io::Write;
use std::panic;
use std::path::{Path, PathBuf};
use std::sync::OnceLock;

use chrono::{Duration, Local};
use dirs::data_local_dir;

/// 诊断日志的级别。桥接后 Dart 侧是 `LogLevel.debug` 这一组枚举值。
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum LogLevel {
    Debug,
    Info,
    Warning,
    Error,
}

impl LogLevel {
    fn tag(self) -> &'static str {
        match self {
            LogLevel::Debug => "DEBUG",
            LogLevel::Info => "INFO",
            LogLevel::Warning => "WARNING",
            LogLevel::Error => "ERROR",
        }
    }
}

/// 日志保留天数：按天分文件，超过这个天数的删掉。
const RETENTION_DAYS: i64 = 30;

/// 诊断日志的文件名前缀：`diag-20261204.log`。
///
/// 早期叫 `err-`，那时只记错误；现在 info / warning 也写这里，名字得跟着
/// 内容走 —— 「err 文件里怎么是 App start」是实打实的困惑。
const FILE_PREFIX: &str = "diag-";

/// 老前缀，只在清理和迁移时认：用户升级前留下的 `err-*.log` 不能变成
/// 永远清不掉的孤儿文件。
const LEGACY_PREFIX: &str = "err-";

/// 单个文件的上限。一天写满这么多说明某处在刷屏，换个文件继续写，
/// 不要让它无限长下去把盘吃满。
const MAX_FILE_BYTES: u64 = 16 * 1024 * 1024;

/// 探测目录能否写：和 Dart 侧 `writableAppDataDirectory` 用的是同一个文件名，
/// 两边判断口径一致。
const PROBE_NAME: &str = ".once-power-log-probe";

/// 解析日志目录是一次性的，成功失败都记住，避免每条日志都探测一遍磁盘。
static LOG_DIR: OnceLock<Option<PathBuf>> = OnceLock::new();

/// 清理过期日志每进程只做一次。
static CLEANED: OnceLock<()> = OnceLock::new();

/// 写一条诊断日志。同步：调用返回时内容已经在文件里，崩溃前最后几条不会丢。
///
/// Dart 侧不要直接调这个，走 `core/app_log.dart` 那道门面（里面管着 Rust
/// 起来之前的缓冲和测试用的假 sink）。
#[flutter_rust_bridge::frb(sync)]
pub fn append_log(level: LogLevel, message: String) {
    write_entry(level, &message);
}

/// 挂上 panic 钩子：Rust 侧 panic 的调用栈只有这里能看到。
///
/// 由 `init_app` 调用一次，Dart 侧不需要也不该碰它。保留原有的默认钩子，
/// `flutter run` 里仍然能看到标准输出那一份。
#[flutter_rust_bridge::frb(ignore)]
pub fn install_panic_hook() {
    let previous = panic::take_hook();
    panic::set_hook(Box::new(move |info| {
        // 调用栈可能几百行、release 下又大多是 `<unknown>`，截断一下：
        // 日志是给人看线索的，不是拿来塞满磁盘的。
        let trace = std::backtrace::Backtrace::force_capture().to_string();
        let trace: String = trace.chars().take(4000).collect();
        write_entry(LogLevel::Error, &format!("PANIC: {info}\n{trace}"));
        previous(info);
    }));
}

fn write_entry(level: LogLevel, message: &str) {
    // 调试构建同时打到控制台，省得为了看一眼去翻文件；发布版 stdout 反正看不见。
    #[cfg(debug_assertions)]
    println!("[RUST] [{}] {}", level.tag(), message);

    let Some(dir) = log_dir() else {
        // 两处目录都写不进去：只能退回标准错误，不打断调用方。
        eprintln!("[RUST LOG] no writable log directory: [{level:?}] {message}");
        return;
    };

    if CLEANED.get().is_none() {
        CLEANED.set(()).ok();
        migrate_legacy_names(&dir);
        cleanup(&dir);
    }

    let file = current_file(&dir);
    let Ok(mut handle) = OpenOptions::new().create(true).append(true).open(&file) else {
        return;
    };
    // 多行消息（异常 + 调用栈）除首行外都缩进，方便分辨一条日志到哪结束。
    let body = message.replace('\n', "\n    ");
    let timestamp = Local::now().format("%Y-%m-%d %H:%M:%S%.3f");
    let _ = handle.write_all(format!("[{timestamp}] [{}] {body}\n", level.tag()).as_bytes());
    let _ = handle.flush();
}

/// 日志目录：软件目录优先，装进 Program Files 时退回本地应用数据目录。
///
/// 和 Dart 侧 `writableAppDataDirectory('logs', probeName: …)` 同一套规则，
/// 这样「操作流水」（`log_r*.log`）和诊断日志（`diag-*.log`）落在同一个文件夹
/// 里，用户只需要找一个地方。
fn log_dir() -> Option<PathBuf> {
    LOG_DIR.get_or_init(resolve_log_dir).clone()
}

fn resolve_log_dir() -> Option<PathBuf> {
    let mut candidates: Vec<PathBuf> = Vec::new();
    if let Ok(exe) = std::env::current_exe() {
        if let Some(parent) = exe.parent() {
            candidates.push(parent.join("logs"));
        }
    }
    if let Some(base) = data_local_dir() {
        candidates.push(base.join("OncePower").join("logs"));
    }

    for dir in candidates {
        if create_dir_all(&dir).is_err() {
            continue;
        }
        // 目录建得出来不代表写得进去（只读盘、权限受限），摸一个文件验证。
        let probe = dir.join(PROBE_NAME);
        if std::fs::write(&probe, b"").is_err() {
            continue;
        }
        let _ = remove_file(&probe);
        return Some(dir);
    }
    None
}

/// 今天该写的文件：`diag-20261204.log`，写满上限就换成 `diag-20261204-2.log`。
fn current_file(dir: &Path) -> PathBuf {
    let date = Local::now().format("%Y%m%d").to_string();
    let first = dir.join(format!("{FILE_PREFIX}{date}.log"));
    if file_size(&first) < MAX_FILE_BYTES {
        return first;
    }
    for index in 2..1000u32 {
        let path = dir.join(format!("{FILE_PREFIX}{date}-{index}.log"));
        if file_size(&path) < MAX_FILE_BYTES {
            return path;
        }
    }
    // 一天写满 1000 个 16MB 文件：正常路径到不了，直接继续写第一个。
    first
}

fn file_size(path: &Path) -> u64 {
    std::fs::metadata(path).map(|meta| meta.len()).unwrap_or(0)
}

/// 把老版本留下的 `err-*.log` 改名成 `diag-*.log`。
///
/// 只改名字不搬内容：改完接着往同一个文件追加，用户的日志不会因为一次升级
/// 就地断成两截。同名目标已存在时跳过，宁可留着旧文件，也不覆盖。
fn migrate_legacy_names(dir: &Path) {
    let Ok(entries) = read_dir(dir) else {
        return;
    };
    for entry in entries.flatten() {
        let name = entry.file_name().to_string_lossy().to_string();
        let Some(rest) = name.strip_prefix(LEGACY_PREFIX) else {
            continue;
        };
        let target = dir.join(format!("{FILE_PREFIX}{rest}"));
        if target.exists() {
            continue;
        }
        let _ = std::fs::rename(entry.path(), target);
    }
}

/// 删掉超过保留天数的日志。只认 `diag-日期` / `err-日期` 开头的文件，
/// 动不到旁边的 `log_r*.log` 操作流水。
fn cleanup(dir: &Path) {
    let cutoff = (Local::now() - Duration::days(RETENTION_DAYS))
        .format("%Y%m%d")
        .to_string();
    let Ok(entries) = read_dir(dir) else {
        return;
    };
    for entry in entries.flatten() {
        let name = entry.file_name().to_string_lossy().to_string();
        let Some(date) = log_date_of(&name) else {
            continue;
        };
        if date < cutoff.as_str() {
            let _ = remove_file(entry.path());
        }
    }
}

/// 从 `diag-20261204.log` / `diag-20261204-2.log`（以及老名字 `err-…`）里
/// 取 `20261204`。
fn log_date_of(name: &str) -> Option<&str> {
    let rest = name
        .strip_prefix(FILE_PREFIX)
        .or_else(|| name.strip_prefix(LEGACY_PREFIX))?;
    let date = rest.get(..8)?;
    if date.chars().all(|c| c.is_ascii_digit()) {
        Some(date)
    } else {
        None
    }
}
