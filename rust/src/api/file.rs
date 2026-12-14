use std::{
    collections::{BTreeMap, HashMap},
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
        image::read_photo_meta_from,
        model::{ExtensionRule, FileInfo, FileType, MetaInfo, VisualInfo},
    },
    frb_generated::StreamSink,
};
use std::{fs::File, io::Read};

/// 图片头部读取长度，与 image.rs 的 EXIF_HEAD_BYTES 保持一致。
/// 扫描时一次 open 读到这个长度，EXIF 和尺寸都从内存解析。
const SCAN_HEAD_BYTES: usize = 256 * 1024;

// 任务期间全局遮罩禁止操作 → 同时只会有一个任务，全局标志不会互踩。
static CANCEL: OnceLock<Arc<AtomicBool>> = OnceLock::new();

/// rayon 默认按 CPU 核心数起线程。16/24 核机器上同时整文件读十几个大图，
/// 磁盘 IO 争抢反而更慢（核心越多越慢）；旧项目最多 8 个 isolate，这里对齐。
///
/// build_global 一个进程只能调一次，用 OnceLock 包住。万一别处先把 rayon
/// 初始化了（Err 只可能是这一种情况），就沿用那边的配置，不要 panic。
static RAYON_INIT: OnceLock<()> = OnceLock::new();

fn ensure_rayon_pool() {
    RAYON_INIT.get_or_init(|| {
        let _ = rayon::ThreadPoolBuilder::new()
            .num_threads(8)
            .build_global();
    });
}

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

fn read_visual_meta(
    p: &str,
    file_type: FileType,
    head: &[u8],
) -> (Option<VisualInfo>, Option<MetaInfo>) {
    match file_type {
        FileType::Image => {
            let (visual, photo) = read_photo_meta_from(p, head);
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

    // 一次 open 同时拿 metadata 和文件头：原来 metadata / exif / imagesize
    // 各 open 一次，冷盘或杀软实时防护下每次几十毫秒，42 张图累计数秒。
    // 文件夹无法用 File::open（会失败或只读），退回 std::fs::metadata。
    let mut opened = File::open(p).ok();
    let md = opened
        .as_ref()
        .and_then(|f| f.metadata().ok())
        .or_else(|| std::fs::metadata(p).ok());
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
    // 只有图片的 EXIF / 尺寸从文件头里解析；视频、音频、其他类型不需要这 256KB
    // 头部：拖入一批几百 MB 的视频时对每个文件先白读 256KB，机械盘上光这一下
    // 就要多花好几百毫秒。仍然复用上面那一次 open，不再单独 open。
    let mut head = Vec::new();
    if file_type == FileType::Image {
        if let Some(f) = opened.as_mut() {
            let mut buf = vec![0u8; SCAN_HEAD_BYTES];
            if let Ok(len) = f.read(&mut buf) {
                buf.truncate(len);
                head = buf;
            }
        }
    }
    let (visual, meta) = read_visual_meta(raw, file_type, &head);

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
/// 顺序保证：每个文件在下标里有序号，单线程按下标顺序 sink.add；先完成的
/// 后面文件先放进缓冲，等它前面的下标都到了再一起吐出去。
///
/// 按条流出，不再等一整批（旧版 `chunk_size=16` 的批）解析完才发：拖入几个
/// 视频时，第一个视频 20ms 就能出现在列表里，不用等剩下 15 个（尤其是机械盘
/// / 网络盘上慢的那个）都读完。`chunk_size` 保留在签名里兼容旧绑定，已不再
/// 参与分批。
///
/// 进度：Dart 侧 done / paths.length，不需要额外进度事件
#[flutter_rust_bridge::frb]
pub fn get_file_info(
    sink: StreamSink<FileInfo>,
    paths: Vec<String>,
    rules: Vec<ExtensionRule>,
    chunk_size: u32,
) -> anyhow::Result<()> {
    ensure_rayon_pool();
    let cancel = cancel_flag();
    cancel.store(false, Ordering::Relaxed);
    let _ = chunk_size;
    let rules: HashMap<String, FileType> = rules
        .into_iter()
        .map(|r| (r.ext.to_ascii_lowercase(), r.file_type))
        .collect();

    let (tx, rx) = std::sync::mpsc::channel::<(usize, FileInfo)>();
    let mut pending: BTreeMap<usize, FileInfo> = BTreeMap::new();
    let mut next = 0usize;
    rayon::scope(|scope| {
        let worker_cancel = cancel.clone();
        scope.spawn(move |_| {
            paths.par_iter().enumerate().for_each(|(i, raw)| {
                if worker_cancel.load(Ordering::Relaxed) {
                    return;
                }
                let info = process_one(raw, &rules);
                // 接收端已经走了（取消 / 取消订阅）就丢掉，别再排队。
                let _ = tx.send((i, info));
            });
            // tx 在这里 drop，主线程的 for 循环随之结束。
        });
        for (i, info) in rx {
            if cancel.load(Ordering::Relaxed) {
                break;
            }
            pending.insert(i, info);
            // 只吐连续的前缀：第 0 个到了就先发第 0 个，不用等第 1 个。
            while let Some(info) = pending.remove(&next) {
                if sink.add(info).is_err() {
                    // 接收端没了（Dart 取消订阅）：连后面的文件一起停，别再白解析。
                    cancel.store(true, Ordering::Relaxed);
                    break;
                }
                next += 1;
            }
            if cancel.load(Ordering::Relaxed) {
                break;
            }
        }
    });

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
