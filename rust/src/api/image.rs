use rexif::ExifTag;

use crate::api::{
    av::parse_capture,
    gps,
    log::write_error,
    model::{PhotoMetaInfo, VisualInfo},
};

fn read_image_size(p: &str) -> VisualInfo {
    let mut visual = VisualInfo::default();
    match imagesize::size(p) {
        Ok(size) => {
            visual.width = size.width as u32;
            visual.height = size.height as u32;
        }
        Err(why) => write_error(&format!("Error getting dimensions for {}: {:?}", p, why)),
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
                None => write_error(&format!(
                    "Invalid GPS coordinates in {}: lat={}, lon={}",
                    p, lat, lon
                )),
            }
        }
    }

    (Some(read_image_size(p)), info)
}
