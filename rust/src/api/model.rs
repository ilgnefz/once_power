use flutter_rust_bridge::frb;

#[frb(non_opaque)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum FileType {
    Image,
    Video,
    Audio,
    Document,
    Archive,
    Folder,
    Other,
}

#[frb(non_opaque)]
#[derive(Debug, Clone)]
pub struct ExtensionRule {
    pub extension: String,
    pub file_type: FileType,
}

#[frb(non_opaque)]
#[derive(Debug, Clone, Default)]
pub struct AudioMetaInfo {
    pub title: String,
    pub artist: String,
    pub album: String,
    pub year: String,
}

#[frb(non_opaque)]
#[derive(Debug, Clone, Default)]
pub struct PhotoMetaInfo {
    pub make: Option<String>,
    pub model: Option<String>,
    pub capture: Option<i64>,
    /// GPS 原始坐标（WGS-84）：Google 地图 / OpenStreetMap 直接用。
    pub latitude: Option<f64>,
    pub longitude: Option<f64>,
    /// 火星坐标（GCJ-02）：高德 / 腾讯地图用；境外与上面两个值相同。
    pub gcj_latitude: Option<f64>,
    pub gcj_longitude: Option<f64>,
}

#[frb(non_opaque)]
#[derive(Debug, Clone, Default)]
pub struct VideoMetaInfo {
    pub make: Option<String>,
    pub model: Option<String>,
    pub capture: Option<i64>,
}

#[frb(non_opaque)]
#[derive(Debug, Clone)]
pub enum MetaInfo {
    Audio { audio: AudioMetaInfo },
    Photo { photo: PhotoMetaInfo },
    Video { video: VideoMetaInfo },
}

#[frb(non_opaque)]
#[derive(Debug, Clone, Default)]
pub struct VisualInfo {
    pub width: u32,
    pub height: u32,
    pub thumbnail: Option<Vec<u8>>,
}

#[frb(non_opaque)]
#[derive(Debug, Clone)]
pub struct FileInfo {
    pub id: String,
    #[frb(non_final)]
    pub name: String,
    #[frb(non_final)]
    pub new_name: String,
    #[frb(non_final)]
    pub folder: String,
    #[frb(non_final)]
    pub path: String,
    #[frb(non_final)]
    pub temp_path: String,
    #[frb(non_final)]
    pub extension: String,
    #[frb(non_final)]
    pub new_extension: String,
    #[frb(non_final)]
    pub created: Option<i64>,
    #[frb(non_final)]
    pub modified: Option<i64>,
    #[frb(non_final)]
    pub accessed: Option<i64>,
    pub size: u64,
    #[frb(non_final)]
    pub file_type: FileType,
    #[frb(non_final)]
    pub visual: Option<VisualInfo>,
    pub meta: Option<MetaInfo>,
    #[frb(non_final)]
    pub group: String,
    #[frb(non_final)]
    pub check: bool,
}
