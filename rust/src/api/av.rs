use chrono::NaiveDateTime;
use exiftool_rs::{ExifTool, Tag};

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

/// 按 name 取一个 tag 的显示值，语义对齐 exiftool-rs 的 `get_info()`：
/// 同名 tag 取 priority 最高的；priority 相同则保留先出现的那个。
/// 默认 `print_conv=true`，所以 value 就是 `print_value`（见 Options::default）。
///
/// 旧项目用 `collect::<HashMap>()`（后写覆盖，取最后一个），和 `image_info()`
/// 的 priority 语义并不相同。这里要保持当前行为，只省掉「全量 tag 转字符串」。
fn tag_value<'a>(tags: &'a [Tag], name: &str) -> Option<&'a str> {
    let mut best: Option<&Tag> = None;
    for tag in tags.iter().filter(|t| t.name == name) {
        if best.map_or(true, |b| tag.priority > b.priority) {
            best = Some(tag);
        }
    }
    best.map(|t| t.print_value.as_str())
}

/// 按候选标签顺序取第一个非 0 的尺寸
fn first_dim(tags: &[Tag], keys: &[&str]) -> u32 {
    keys.iter()
        .find_map(|k| {
            tag_value(tags, k)
                .and_then(|v| v.parse::<u32>().ok())
                .filter(|&v| v != 0)
        })
        .unwrap_or(0)
}

pub fn read_audio_meta(p: &str) -> AudioMetaInfo {
    let mut info = AudioMetaInfo::default();
    let et = ExifTool::new();
    // extract_info 只解析出 Vec<Tag>，不做 image_info() 那一步「所有 tag
    // 转字符串塞 HashMap」的全量转换；这里只 clone 用到的 4 个字段。
    if let Ok(tags) = et.extract_info(p) {
        if let Some(v) = tag_value(&tags, "Title") {
            info.title = v.to_string();
        }
        if let Some(v) = tag_value(&tags, "Artist") {
            info.artist = v.to_string();
        }
        if let Some(v) = tag_value(&tags, "Album") {
            info.album = v.to_string();
        }
        if let Some(v) = tag_value(&tags, "Date") {
            info.year = v.to_string();
        }
    }
    info
}

/// 1.x 会为每个实例起一条 8MB 栈的 worker 线程并重放整套 Perl 解释器，
/// 批量扫描时必卡。锁在 0.6.1，见 Cargo.toml 注释。
pub fn read_video_meta(p: &str) -> (Option<VisualInfo>, VideoMetaInfo) {
    let mut visual = VisualInfo::default();
    let mut info = VideoMetaInfo::default();
    let et = ExifTool::new();
    // 同 read_audio_meta：绕开 image_info() 的全量转换，只取用到的几个 tag。
    if let Ok(tags) = et.extract_info(p) {
        visual.width = first_dim(&tags, &["SourceImageWidth", "ImageWidth"]);
        visual.height = first_dim(&tags, &["SourceImageHeight", "ImageHeight"]);

        info.make = tag_value(&tags, "AndroidMake")
            .filter(|v| !v.is_empty())
            .map(str::to_string);
        info.model = tag_value(&tags, "AndroidModel")
            .filter(|v| !v.is_empty())
            .map(str::to_string);

        info.capture = ["CreateDate", "MediaCreateDate", "TrackCreateDate"]
            .iter()
            .find_map(|k| tag_value(&tags, k))
            .and_then(parse_capture);
    }
    (Some(visual), info)
}
