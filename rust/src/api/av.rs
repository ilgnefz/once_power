use std::collections::HashMap;

use chrono::NaiveDateTime;
use exiftool_rs::ExifTool;

use crate::api::model::{AudioMetaInfo, VideoMetaInfo, VisualInfo};

/// 从 EXIF 日期（如 "2020:03:10 18:56:08"）解析出毫秒时间戳
pub(crate) fn parse_capture(date_str: &str) -> Option<i64> {
    let trimmed = date_str.trim();
    if trimmed.is_empty() {
        return None;
    }
    let s: String = trimmed.chars().take(19).collect();
    let mut parts = s.split_whitespace();
    let date_part = parts.next()?.replace(':', "-");
    let time_part = parts.next().unwrap_or("00:00:00");
    NaiveDateTime::parse_from_str(&format!("{} {}", date_part, time_part), "%Y-%m-%d %H:%M:%S")
        .ok()
        .map(|dt| dt.and_utc().timestamp_millis())
}

/// 按候选标签顺序取第一个非 0 的尺寸
fn first_dim(tags: &HashMap<String, String>, keys: &[&str]) -> u32 {
    keys.iter()
        .find_map(|k| {
            tags.get(*k)
                .and_then(|v| v.parse::<u32>().ok())
                .filter(|&v| v != 0)
        })
        .unwrap_or(0)
}

pub fn read_audio_meta(p: &str) -> AudioMetaInfo {
    let mut info = AudioMetaInfo::default();
    let et = ExifTool::new();
    if let Ok(tags) = et.image_info(p) {
        if let Some(v) = tags.get("Title") {
            info.title = v.clone();
        }
        if let Some(v) = tags.get("Artist") {
            info.artist = v.clone();
        }
        if let Some(v) = tags.get("Album") {
            info.album = v.clone();
        }
        if let Some(v) = tags.get("Date") {
            info.year = v.clone();
        }
    }
    info
}

/// `image_info()` 与 0.6.x 的返回类型一致（`HashMap<String, String>`），
/// 但 1.x 会为每个实例起一条 8MB 栈的 worker 线程并重放整套 Perl 解释器，
/// 批量扫描时必卡。锁在 0.6.1，见 Cargo.toml 注释。
pub fn read_video_meta(p: &str) -> (Option<VisualInfo>, VideoMetaInfo) {
    let mut visual = VisualInfo::default();
    let mut info = VideoMetaInfo::default();
    let et = ExifTool::new();
    if let Ok(tags) = et.image_info(p) {
        visual.width = first_dim(&tags, &["SourceImageWidth", "ImageWidth"]);
        visual.height = first_dim(&tags, &["SourceImageHeight", "ImageHeight"]);

        info.make = tags.get("AndroidMake").filter(|v| !v.is_empty()).cloned();
        info.model = tags.get("AndroidModel").filter(|v| !v.is_empty()).cloned();

        info.capture = ["CreateDate", "MediaCreateDate", "TrackCreateDate"]
            .iter()
            .find_map(|k| tags.get(*k))
            .and_then(|v| parse_capture(v));
    }
    (Some(visual), info)
}
