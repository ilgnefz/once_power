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

fn read_image_size(p: &str) -> VisualInfo {
    let mut visual = VisualInfo::default();
    match imagesize::size(p) {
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

pub fn read_photo_meta(p: &str) -> (Option<VisualInfo>, PhotoMetaInfo) {
    let mut info = PhotoMetaInfo::default();
    if let Ok(exif) = rexif::parse_file(p) {
        // GPS 的经纬度与半球标记是分开的 entry，先收集、出循环后再统一解析。
        let mut latitude = None;
        let mut longitude = None;
        let mut latitude_ref = None;
        let mut longitude_ref = None;

        for entry in exif.entries {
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

    (Some(read_image_size(p)), info)
}
