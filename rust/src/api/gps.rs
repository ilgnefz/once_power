//! GPS 坐标解析与坐标系转换。
//!
//! 相机写进 EXIF 的是 **WGS-84**（GPS 原始坐标）：
//!
//! - Google 地图、OpenStreetMap、Bing 直接使用 WGS-84；
//! - 高德 / 腾讯在国内显示的是 **GCJ-02**（火星坐标），不偏移直接标会偏
//!   100~700 米，必须转换；境外没有偏移，两套坐标相等。
//!
//! EXIF 里的 `GPSLatitude` / `GPSLongitude` 是「度、分、秒」三个有理数，
//! 半球由 `GPSLatitudeRef`（N/S）、`GPSLongitudeRef`（E/W）单独给出 ——
//! 只取绝对值不读 ref，南半球 / 西半球的照片会落到镜像位置。

use std::f64::consts::PI;

use rexif::TagValue;

/// 一份经纬度，单位十进制度。
///
/// 只在 crate 内部流转（[`crate::api::image`] 用它装结果），不进 FFI。
#[derive(Debug, Clone, Copy, PartialEq)]
pub(crate) struct Coordinate {
    pub latitude: f64,
    pub longitude: f64,
}

/// 解析 EXIF 的度分秒数组：`[度, 分, 秒]` → 十进制度。
///
/// 个别相机把「秒」写成 `0/0`（分母为 0），这里按 0 处理，不让一个坏分量
/// 把整张照片的坐标废掉；少于 3 个分量才认为数据不可用。
fn parse_dms(value: &TagValue) -> Option<f64> {
    let TagValue::URational(parts) = value else {
        return None;
    };
    if parts.len() < 3 {
        return None;
    }
    let component = |index: usize| -> f64 {
        let part = parts[index];
        if part.denominator == 0 {
            0.0
        } else {
            part.value()
        }
    };
    let (degrees, minutes, seconds) = (component(0), component(1), component(2));
    Some(degrees + minutes / 60.0 + seconds / 3600.0)
}

/// 由 EXIF 的经纬度与半球标记解析出 WGS-84 坐标。
///
/// `lat_ref` / `lon_ref` 缺省时按 N / E 处理（绝大多数相机都写，丢了也当北纬
/// 东经更安全）；`S`、`W` 取负。超出 ±90 / ±180 或在赤道原点的数据视为无效。
pub(crate) fn parse_gps(
    latitude: &TagValue,
    latitude_ref: Option<&str>,
    longitude: &TagValue,
    longitude_ref: Option<&str>,
) -> Option<Coordinate> {
    let mut lat = parse_dms(latitude)?;
    let mut lon = parse_dms(longitude)?;

    if latitude_ref.is_some_and(is_south) {
        lat = -lat;
    }
    if longitude_ref.is_some_and(is_west) {
        lon = -lon;
    }

    if !(-90.0..=90.0).contains(&lat) || !(-180.0..=180.0).contains(&lon) {
        return None;
    }
    // 0,0 在几内亚湾，实际拍摄几乎不可能；更多是「有 GPS 标签但没写值」的脏数据。
    if lat == 0.0 && lon == 0.0 {
        return None;
    }
    Some(Coordinate {
        latitude: lat,
        longitude: lon,
    })
}

fn is_south(reference: &str) -> bool {
    reference.trim().eq_ignore_ascii_case("S")
}

fn is_west(reference: &str) -> bool {
    reference.trim().eq_ignore_ascii_case("W")
}

/// WGS-84 → GCJ-02（火星坐标，高德 / 腾讯用）。
///
/// 境外原样返回：GCJ-02 的偏移只在中国大陆范围内生效，国外加偏反而会错。
pub(crate) fn wgs84_to_gcj02(latitude: f64, longitude: f64) -> Coordinate {
    if is_out_of_china(latitude, longitude) {
        return Coordinate {
            latitude,
            longitude,
        };
    }

    // Krasovsky 1940 椭球参数。
    const A: f64 = 6378245.0;
    const EE: f64 = 0.006_693_421_622_965_943;

    let mut lat_offset = transform_lat(longitude - 105.0, latitude - 35.0);
    let mut lon_offset = transform_lon(longitude - 105.0, latitude - 35.0);

    let rad_lat = latitude / 180.0 * PI;
    let magic = 1.0 - EE * rad_lat.sin() * rad_lat.sin();
    let sqrt_magic = magic.sqrt();

    lat_offset = (lat_offset * 180.0) / ((A * (1.0 - EE)) / (magic * sqrt_magic) * PI);
    lon_offset = (lon_offset * 180.0) / (A / sqrt_magic * rad_lat.cos() * PI);

    Coordinate {
        latitude: latitude + lat_offset,
        longitude: longitude + lon_offset,
    }
}

/// 是否在中国大陆范围外（含港澳台与境外）。
///
/// 用粗略外接矩形判断即可：GCJ-02 的偏移量级是「米」，边界上一个矩形误差
/// 只会让边缘几百米范围多偏或少偏一点，不影响地图标注。
fn is_out_of_china(latitude: f64, longitude: f64) -> bool {
    !(18.15..=53.55).contains(&latitude) || !(73.66..=135.05).contains(&longitude)
}

fn transform_lat(x: f64, y: f64) -> f64 {
    let mut ret = -100.0 + 2.0 * x + 3.0 * y + 0.2 * y * y + 0.1 * x * y + 0.2 * x.abs().sqrt();
    ret += (20.0 * (6.0 * PI * x).sin() + 20.0 * (2.0 * PI * x).sin()) * 2.0 / 3.0;
    ret += (20.0 * (PI * y).sin() + 40.0 * (PI / 3.0 * y).sin()) * 2.0 / 3.0;
    ret += (160.0 * (PI / 12.0 * y).sin() + 320.0 * (PI / 30.0 * y).sin()) * 2.0 / 3.0;
    ret
}

fn transform_lon(x: f64, y: f64) -> f64 {
    let mut ret = 300.0 + x + 2.0 * y + 0.1 * x * x + 0.1 * x * y + 0.1 * x.abs().sqrt();
    ret += (20.0 * (6.0 * PI * x).sin() + 20.0 * (2.0 * PI * x).sin()) * 2.0 / 3.0;
    ret += (20.0 * (PI * x).sin() + 40.0 * (PI / 3.0 * x).sin()) * 2.0 / 3.0;
    ret += (150.0 * (PI / 12.0 * x).sin() + 300.0 * (PI / 30.0 * x).sin()) * 2.0 / 3.0;
    ret
}

#[cfg(test)]
mod tests {
    use super::*;
    use rexif::URational;

    fn dms(degrees: u32, minutes: u32, seconds_num: u32, seconds_den: u32) -> TagValue {
        TagValue::URational(vec![
            URational {
                numerator: degrees,
                denominator: 1,
            },
            URational {
                numerator: minutes,
                denominator: 1,
            },
            URational {
                numerator: seconds_num,
                denominator: seconds_den,
            },
        ])
    }

    #[test]
    fn parses_degrees_minutes_seconds() {
        // 31°17'47.1336" → 31.296426...
        let value = dms(31, 17, 471_336, 10_000);
        let parsed = parse_dms(&value).unwrap();
        assert!((parsed - 31.296_426).abs() < 1e-6, "{parsed}");
    }

    #[test]
    fn applies_hemisphere_reference() {
        let lat = dms(31, 17, 471_336, 10_000);
        let lon = dms(121, 30, 129_024, 10_000);

        let north_east = parse_gps(&lat, Some("N"), &lon, Some("E")).unwrap();
        assert!(north_east.latitude > 0.0 && north_east.longitude > 0.0);

        let south_west = parse_gps(&lat, Some("S"), &lon, Some("W")).unwrap();
        assert!((south_west.latitude + north_east.latitude).abs() < 1e-9);
        assert!((south_west.longitude + north_east.longitude).abs() < 1e-9);
    }

    #[test]
    fn rejects_invalid_and_null_island() {
        let zero = dms(0, 0, 0, 1);
        assert!(parse_gps(&zero, Some("N"), &zero, Some("E")).is_none());

        let too_far = dms(120, 0, 0, 1);
        let lon = dms(10, 0, 0, 1);
        assert!(parse_gps(&too_far, Some("N"), &lon, Some("E")).is_none());
    }

    #[test]
    fn converts_beijing_into_gcj02() {
        // 北京天安门 WGS-84：39.9087, 116.3975 → GCJ-02 约 39.9101, 116.4037
        let gcj = wgs84_to_gcj02(39.9087, 116.3975);
        assert!((gcj.latitude - 39.9101).abs() < 0.001, "{}", gcj.latitude);
        assert!(
            (gcj.longitude - 116.4037).abs() < 0.001,
            "{}",
            gcj.longitude
        );
    }

    #[test]
    fn converts_camera_sample_into_gcj02() {
        // 实拍样张：31°17'47.1336" N, 121°30'12.9024" E（上海）
        let lat = dms(31, 17, 471_336, 10_000);
        let lon = dms(121, 30, 129_024, 10_000);
        let wgs = parse_gps(&lat, Some("N"), &lon, Some("E")).unwrap();
        assert!((wgs.latitude - 31.296_426).abs() < 1e-6, "{}", wgs.latitude);
        assert!(
            (wgs.longitude - 121.503_584).abs() < 1e-6,
            "{}",
            wgs.longitude
        );

        let gcj = wgs84_to_gcj02(wgs.latitude, wgs.longitude);
        assert!((gcj.latitude - 31.294_425).abs() < 1e-5, "{}", gcj.latitude);
        assert!(
            (gcj.longitude - 121.508_008).abs() < 1e-5,
            "{}",
            gcj.longitude
        );
    }

    #[test]
    fn leaves_overseas_coordinates_untouched() {
        let gcj = wgs84_to_gcj02(35.6586, 139.7454); // 东京塔
        assert_eq!(gcj.latitude, 35.6586);
        assert_eq!(gcj.longitude, 139.7454);
    }
}
