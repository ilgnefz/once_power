use std::{
    collections::HashMap,
    path::Path,
    sync::{
        atomic::{AtomicBool, Ordering},
        Arc, OnceLock,
    },
};

use rayon::prelude::*;
use uuid::Uuid;

use crate::{
    api::{
        av::{read_audio_meta, read_video_meta},
        image::read_photo_meta,
        model::{ExtensionRule, FileInfo, FileType, MetaInfo, VisualInfo},
    },
    frb_generated::StreamSink,
};

// 任务期间全局遮罩禁止操作 → 同时只会有一个任务，全局标志不会互踩。
static CANCEL: OnceLock<Arc<AtomicBool>> = OnceLock::new();

fn cancel_flag() -> Arc<AtomicBool> {
    CANCEL
        .get_or_init(|| Arc::new(AtomicBool::new(false)))
        .clone()
}

/// 同步函数：只置一个原子标志。若将来上 Web 且 sync 受限，去掉 #[frb(sync)]
/// Dart 侧改成 unawaited(cancelScan()) 即可
#[flutter_rust_bridge::frb(sync)]
pub fn cancel_scan() {
    cancel_flag().store(true, Ordering::Relaxed);
}

fn read_visual_meta(p: &str, file_type: FileType) -> (Option<VisualInfo>, Option<MetaInfo>) {
    match file_type {
        FileType::Image => {
            let (visual, photo) = read_photo_meta(p);
            (visual, Some(MetaInfo::Photo { photo }))
        }
        FileType::Video => {
            let (visual, video) = read_video_meta(p);
            (visual, Some(MetaInfo::Video { video }))
        }
        FileType::Audio => (
            None,
            Some(MetaInfo::Audio {
                audio: read_audio_meta(p),
            }),
        ),
        _ => (None, None),
    }
}

fn get_timestamp(time: std::time::SystemTime) -> Option<i64> {
    let epoch = std::time::UNIX_EPOCH;
    let ms = match time.duration_since(epoch) {
        Ok(d) => d.as_millis() as i64,
        Err(_) => -(epoch.duration_since(time).ok()?.as_millis() as i64),
    };
    Some(ms)
}

/// 计算文件夹的总大小（包括所有子文件和子文件夹）
fn calculate_dir_size(path: &Path) -> u64 {
    let mut total_size = 0;

    if let Ok(entries) = std::fs::read_dir(path) {
        for entry in entries {
            if let Ok(entry) = entry {
                let entry_path = entry.path();
                if let Ok(metadata) = std::fs::metadata(&entry_path) {
                    if metadata.is_dir() {
                        total_size += calculate_dir_size(&entry_path);
                    } else {
                        total_size += metadata.len();
                    }
                }
            }
        }
    }

    total_size
}

/// 拆分「名称 + 后缀」。
///
/// 只有后缀、没有名称的文件（`.png`、`.gitignore`）把点后面整段当后缀，名称留空：
/// 这类文件在重命名面板里应该显示成「空名 + 后缀」，而不是把 `.gitignore` 当成名字。
/// 后缀保留原始大小写（`photo.JPG` → `JPG`），只有查分类表时才转小写。
/// 口径与 Dart 侧 `extOf` 保持一致。
fn split_name_ext(file_name: &str) -> (&str, String) {
    match file_name.rfind('.') {
        // 没有点，或者以点结尾（`readme.`）：整段都是名称，没有后缀。
        None => (file_name, String::new()),
        Some(dot) if dot + 1 == file_name.len() => (&file_name[..dot], String::new()),
        // 点在最前：`.gitignore` → ("", "gitignore")
        Some(0) => ("", file_name[1..].to_string()),
        Some(dot) => (&file_name[..dot], file_name[dot + 1..].to_string()),
    }
}

/// 单文件采集：纯函数、无共享可变状态，可安全并行
fn process_one(raw: &str, rules: &HashMap<String, FileType>) -> FileInfo {
    let p = Path::new(raw);
    let md = std::fs::metadata(p).ok();
    let is_folder = md.as_ref().map(|m| m.is_dir()).unwrap_or(false);
    let full_name = p
        .file_name()
        .map(|s| s.to_string_lossy().into_owned())
        .unwrap_or_default();
    // 目录不拆后缀：`my.folder` 要是被拆成 `my` + `folder`，列表里就只剩 `my`。
    let (name, extension) = if is_folder {
        (full_name.clone(), String::new())
    } else {
        let (name, ext) = split_name_ext(&full_name);
        (name.to_string(), ext)
    };
    let file_type = if is_folder {
        FileType::Folder
    } else {
        // 分类表的键是小写的，ext 本身保留原始大小写（`photo.JPG` 的 ext 就是 `JPG`）。
        rules
            .get(&extension.to_ascii_lowercase())
            .cloned()
            .unwrap_or(FileType::Other)
    };
    let (visual, meta) = read_visual_meta(raw, file_type);

    let folder = p
        .parent()
        .map(|s| s.to_string_lossy().into_owned())
        .unwrap_or_default();

    let size = if is_folder {
        calculate_dir_size(p)
    } else {
        md.as_ref().map(|m| m.len()).unwrap_or(0)
    };

    let new_name = name.clone();
    let new_extension = extension.clone();

    FileInfo {
        id: Uuid::new_v4().to_string(),
        name,
        new_name,
        ext: extension,
        new_ext: new_extension,
        folder,
        path: raw.to_string(),
        temp_path: String::new(),
        created: md
            .as_ref()
            .and_then(|m| m.created().ok())
            .and_then(get_timestamp),
        modified: md
            .as_ref()
            .and_then(|m| m.modified().ok())
            .and_then(get_timestamp),
        accessed: md
            .as_ref()
            .and_then(|m| m.accessed().ok())
            .and_then(get_timestamp),
        size,
        file_type,
        visual,
        meta,
        group: String::new(),
        checked: true,
    }
}

/// Dart 侧签名：
/// ```dart
/// Stream<FileInfo> getFileInfo({
///   required List<String> paths,
///   required List<ExtensionRule> rules,
///   required int chunkSize,
/// })
/// ```
///
/// 顺序保证：批内 par_iter().collect() 按下标写回 → 单线程逐条 sink.add
/// 进度：Dart 侧 done / paths.length，不需要额外进度事件
#[flutter_rust_bridge::frb]
pub fn get_file_info(
    sink: StreamSink<FileInfo>,
    paths: Vec<String>,
    rules: Vec<ExtensionRule>,
    chunk_size: u32,
) -> anyhow::Result<()> {
    let cancel = cancel_flag();
    cancel.store(false, Ordering::Relaxed);
    let rules: HashMap<String, FileType> = rules
        .into_iter()
        .map(|r| (r.ext.to_ascii_lowercase(), r.file_type))
        .collect();
    let chunk = (chunk_size as usize).clamp(1, 4096);

    for group in paths.chunks(chunk) {
        if cancel.load(Ordering::Relaxed) {
            break;
        }
        let batch: Vec<FileInfo> = group
            .par_iter()
            .map(|raw| process_one(raw, &rules))
            .collect();
        for info in batch {
            if sink.add(info).is_err() {
                break;
            }
        }
    }

    Ok(())
}
#[cfg(test)]
mod tests {
    use super::split_name_ext;

    #[test]
    fn split_keeps_normal_name() {
        // 后缀保留原始大小写，不做小写化。
        assert_eq!(split_name_ext("photo.JPG"), ("photo", "JPG".to_string()));
        assert_eq!(
            split_name_ext("archive.tar.gz"),
            ("archive.tar", "gz".to_string())
        );
    }

    #[test]
    fn split_without_ext() {
        assert_eq!(split_name_ext("README"), ("README", String::new()));
        assert_eq!(split_name_ext("照片01"), ("照片01", String::new()));
    }

    #[test]
    fn split_only_ext() {
        assert_eq!(split_name_ext(".png"), ("", "png".to_string()));
        assert_eq!(split_name_ext(".gitignore"), ("", "gitignore".to_string()));
        assert_eq!(split_name_ext(".PNG"), ("", "PNG".to_string()));
        assert_eq!(split_name_ext(".GitIgnore"), ("", "GitIgnore".to_string()));
    }

    #[test]
    fn split_hidden_with_ext_keeps_stem() {
        // 点开头但还有第二个点：仍然是「名字 + 后缀」，不是纯后缀。
        assert_eq!(
            split_name_ext(".eslintrc.json"),
            (".eslintrc", "json".to_string())
        );
    }

    #[test]
    fn split_trailing_dot() {
        assert_eq!(split_name_ext("readme."), ("readme", String::new()));
        assert_eq!(split_name_ext("."), ("", String::new()));
    }
}
