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

use crate::{api::{
    av::{read_audio_meta, read_video_meta}, image::read_photo_meta, model::{ExtensionRule, FileInfo, FileType, MetaInfo, VisualInfo},
}, frb_generated::StreamSink};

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

/// 单文件采集：纯函数、无共享可变状态，可安全并行
fn process_one(raw: &str, rules: &HashMap<String, FileType>) -> FileInfo {
    let p = Path::new(raw);
    let md = std::fs::metadata(p).ok();
    let is_folder = md.as_ref().map(|m| m.is_dir()).unwrap_or(false);
    let extension = p
        .extension()
        .map(|e| e.to_string_lossy().to_lowercase())
        .unwrap_or_default();
    let file_type = if is_folder {
        FileType::Folder
    } else {
        rules.get(&extension).cloned().unwrap_or(FileType::Other)
    };
    let (visual, meta) = read_visual_meta(raw, file_type);

    let name = p
        .file_name()
        .map(|s| s.to_string_lossy().into_owned())
        .unwrap_or_default();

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
        created: md.as_ref().and_then(|m| m.created().ok()).and_then(get_timestamp),
        modified: md.as_ref().and_then(|m| m.modified().ok()).and_then(get_timestamp),
        accessed: md.as_ref().and_then(|m| m.accessed().ok()).and_then(get_timestamp),
        size,
        file_type,
        visual,
        meta,
        group: String::new(),
        checked: true,
    }
}

/// Dart 侧签名：
/// Stream<FileInfo> getFileInfo({
///   required List<String> paths,
///   required List<ExtRule> rules,
///   required int chunkSize,
/// })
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
    let rules: HashMap<String, FileType> = rules.into_iter().map(|r| (r.ext, r.file_type)).collect();
    let chunk = (chunk_size as usize).clamp(1, 4096);

    for group in paths.chunks(chunk) {
        if cancel.load(Ordering::Relaxed) {break;}
        let batch: Vec<FileInfo> = group.par_iter().map(|raw| process_one(raw, &rules)).collect();
        for info in batch {
            if sink.add(info).is_err() { break; }
        }
    }

    Ok(())
}