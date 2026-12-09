use std::fs::File;
use std::io::Read;
use std::path::Path;

use image::{codecs::jpeg::JpegEncoder, DynamicImage, RgbaImage};
use rexif::ExifTag;

use crate::api::{
    av::parse_capture,
    gps,
    log::{append_log, LogLevel},
    model::{PhotoMetaInfo, VisualInfo},
};

/// Flutter 自己解不了、要 Rust 出封面的后缀。以后加 heif 直接往这里塞。
///
/// `image` crate 不带 PSD 解码，这里用的是专门的 `psd` crate（PSD / PSB 都认）。
const COVER_EXTENSIONS: [&str; 2] = ["psd", "psb"];

/// 封面 JPEG 的质量。
const COVER_QUALITY: u8 = 85;

/// 给 [read_image_cover] 生成封面：解合成图 → 缩到 `max_width` → 编 JPEG。
///
/// 返回空 Vec 表示「这个后缀不归我管」或解码失败，界面按没有封面处理
/// （和视频封面失败写空字节的约定一致）。
///
/// PSD 解码很吃内存（8000×8000 的合成图约 256MB RGBA），Dart 侧是串行调用，
/// 这里不要被并发调。
///
/// 只认 8 位 RGB / 灰度：`psd` crate 的取像素是按「每通道 1 字节」写的，
/// CMYK（通道顺序不同）和 16/32 位（每样本多字节）硬解会出花图，不如直接
/// 当失败返回空封面。
pub fn read_image_cover(path: &str, max_width: u32) -> Vec<u8> {
    let ext = Path::new(path)
        .extension()
        .map(|e| e.to_string_lossy().to_ascii_lowercase())
        .unwrap_or_default();
    if !COVER_EXTENSIONS.contains(&ext.as_str()) {
        return Vec::new();
    }
    match build_cover(path, max_width.max(1)) {
        Ok(bytes) => bytes,
        Err(why) => {
            append_log(
                LogLevel::Error,
                format!("Failed to build cover for {}: {why}", path),
            );
            Vec::new()
        }
    }
}

fn build_cover(path: &str, max_width: u32) -> anyhow::Result<Vec<u8>> {
    let bytes = std::fs::read(path)?;
    let psd = psd::Psd::from_bytes(&bytes)?;
    match (psd.color_mode(), psd.depth()) {
        (psd::ColorMode::Rgb | psd::ColorMode::Grayscale, psd::PsdDepth::Eight) => {}
        (mode, depth) => anyhow::bail!("unsupported psd: {mode:?} / {depth:?}"),
    }
    let (width, height) = (psd.width(), psd.height());
    if width == 0 || height == 0 {
        anyhow::bail!("empty image");
    }
    let rgba = RgbaImage::from_raw(width, height, psd.rgba())
        .ok_or_else(|| anyhow::anyhow!("rgba buffer size mismatch"))?;
    let image = DynamicImage::ImageRgba8(rgba);

    let image = if image.width() > max_width {
        // 按比例算高，避免 resize 时把长图压扁。
        let height = (u64::from(image.height()) * u64::from(max_width) / u64::from(image.width()))
            .max(1) as u32;
        image.resize(max_width, height, image::imageops::FilterType::Triangle)
    } else {
        image
    };
    // JPEG 没有 alpha：丢掉透明通道，不然编码器会直接报错。
    let rgb = image.to_rgb8();
    let mut jpeg = Vec::new();
    JpegEncoder::new_with_quality(&mut jpeg, COVER_QUALITY).encode_image(&rgb)?;
    Ok(jpeg)
}

/// 从已读好的文件头解析尺寸，避免为尺寸再 open 一次文件。
///
/// 常规图片（jpeg / png / gif / psd / tiff / webp …）的尺寸都在头部，
/// 256KB 足够 `blob_size` 从内存读出来。极少数格式头部不够时回退按路径读。
///
/// 这样每张图只 open 一次：冷盘或杀软实时防护下，少一次系统调用就是少
/// 几十毫秒 —— 42 张图累计能省出几秒。
fn read_image_size_from(head: &[u8], p: &str) -> VisualInfo {
    let mut visual = VisualInfo::default();
    let size = imagesize::blob_size(head).or_else(|_| imagesize::size(p));
    match size {
        Ok(size) => {
            visual.width = size.width as u32;
            visual.height = size.height as u32;
        }
        Err(why) => append_log(
            LogLevel::Error,
            format!("Error getting dimensions for {}: {:?}", p, why),
        ),
    }
    visual
}

/// 只读这么多字节交给 rexif。EXIF（含 GPS / 拍摄时间 / 厂商型号）在 JPEG /
/// TIFF / HEIC 里都写在文件头部的 APP1 / IFD0 段，重写 Metadata 时这些段
/// 也留在头部；256KB 足够覆盖所有正规相机和手机的输出。
///
/// 关键：不能用 `rexif::parse_file` —— 它内部是 `read_to_end`，把整张图读进
/// 内存。42 张 9MB 的图就是 378MB 磁盘 IO + 378MB 内存拷贝，实测即使 8 路
/// 并行也要 90ms 起，冷盘上更是秒级。只读头部后这项降到 8ms 量级。
const EXIF_HEAD_BYTES: usize = 256 * 1024;

/// 这些格式没有 rexif 能读的 EXIF，尺寸用 `imagesize` 读文件头就够。
/// 元数据留空也和旧项目一致（旧项目对 gif / psd / svg 都不跑 getImageMeta）。
const NO_EXIF_EXTENSIONS: [&str; 5] = ["gif", "psd", "psb", "svg", "avif"];

/// 从已读好的文件头解析 EXIF（不 open 文件）。
fn parse_exif_head(buf: &[u8]) -> Option<Vec<rexif::ExifEntry>> {
    // 必须用 parse_buffer_quiet：parse_buffer 会对每个 EXIF warning 同步
    // eprintln! 到 stderr。warnings 对界面没用，丢弃，别为它阻塞。
    rexif::parse_buffer_quiet(buf)
        .0
        .ok()
        .map(|exif| exif.entries)
}

/// 读文件头：一次 open + 一次 read，供 EXIF 和尺寸共用。
///
/// 冷盘 / 杀软实时防护下，每次 File::open 都有可观开销；原来的实现每张图
/// 要 open 三次（metadata、exif、imagesize 各一次），合成一次后 42 张图能
/// 省下几十次系统调用。
fn read_head(p: &str) -> Vec<u8> {
    let mut buf = vec![0u8; EXIF_HEAD_BYTES];
    match File::open(p).and_then(|mut f| f.read(&mut buf)) {
        Ok(len) => {
            buf.truncate(len);
            buf
        }
        Err(_) => Vec::new(),
    }
}

/// 从已读好的头部解析元数据。扫描路径用它：一次 open 读头，EXIF 和尺寸
/// 都在内存里解析，不再各自 open 文件。
pub fn read_photo_meta_from(p: &str, head: &[u8]) -> (Option<VisualInfo>, PhotoMetaInfo) {
    let mut info = PhotoMetaInfo::default();
    let ext = Path::new(p)
        .extension()
        .map(|e| e.to_string_lossy().to_ascii_lowercase())
        .unwrap_or_default();
    // 用 Option 包一层而不是再嵌一个 if：下面的解析块缩进不用动。
    let entries = if NO_EXIF_EXTENSIONS.contains(&ext.as_str()) || head.is_empty() {
        None
    } else {
        parse_exif_head(head)
    };
    if let Some(entries) = entries {
        // GPS 的经纬度与半球标记是分开的 entry，先收集、出循环后再统一解析。
        let mut latitude = None;
        let mut longitude = None;
        let mut latitude_ref = None;
        let mut longitude_ref = None;

        for entry in entries {
            match entry.tag {
                ExifTag::Make => info.make = Some(entry.value.to_string()),
                ExifTag::Model => info.model = Some(entry.value.to_string()),
                ExifTag::DateTimeOriginal => {
                    info.capture = parse_capture(&entry.value.to_string()).or(info.capture)
                }
                ExifTag::DateTimeDigitized => {
                    info.capture = info
                        .capture
                        .or_else(|| parse_capture(&entry.value.to_string()))
                }
                ExifTag::DateTime => {
                    info.capture = info
                        .capture
                        .or_else(|| parse_capture(&entry.value.to_string()))
                }
                ExifTag::GPSLatitude => latitude = Some(entry.value),
                ExifTag::GPSLongitude => longitude = Some(entry.value),
                // 半球标记是单个 ASCII 字符：N/S、E/W。
                ExifTag::GPSLatitudeRef => latitude_ref = Some(entry.value.to_string()),
                ExifTag::GPSLongitudeRef => longitude_ref = Some(entry.value.to_string()),
                _ => {}
            }
        }

        if let (Some(lat), Some(lon)) = (latitude, longitude) {
            match gps::parse_gps(
                &lat,
                latitude_ref.as_deref(),
                &lon,
                longitude_ref.as_deref(),
            ) {
                Some(wgs84) => {
                    // 境外转换函数原样返回，所以高德那组值任何情况下都能直接用。
                    let gcj02 = gps::wgs84_to_gcj02(wgs84.latitude, wgs84.longitude);
                    info.latitude = Some(wgs84.latitude);
                    info.longitude = Some(wgs84.longitude);
                    info.gcj_latitude = Some(gcj02.latitude);
                    info.gcj_longitude = Some(gcj02.longitude);
                }
                None => append_log(
                    LogLevel::Error,
                    format!("Invalid GPS coordinates in {}: lat={}, lon={}", p, lat, lon),
                ),
            }
        }
    }

    (Some(read_image_size_from(head, p)), info)
}

/// FRB 导出的公开 API 保持不变：打开文件读头后走共享的解析逻辑。
pub fn read_photo_meta(p: &str) -> (Option<VisualInfo>, PhotoMetaInfo) {
    let head = read_head(p);
    read_photo_meta_from(p, &head)
}
