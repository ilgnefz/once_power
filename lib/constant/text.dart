class AppText {
  static const String appName = 'OncePower';
  static const String gitee = 'https://gitee.com/ilgnefz/once_power';
  static const String github = 'https://github.com/ilgnefz/once_power';
  static const String giteeUrl =
      'https://gitee.com/ilgnefz/once_power/raw/master/version.json';
  static final String githubUrl =
      'https://raw.githubusercontent.com/ilgnefz/once_power/refs/heads/v3.0/version.json';
  static const String giteeDownload =
      'https://gitee.com/ilgnefz/once_power/releases';
  static const String githubDownload =
      'https://github.com/ilgnefz/once_power/releases';
  // 高德逆地理编码：location=经度,纬度。
  static const String amapRegeoUrl =
      'https://restapi.amap.com/v3/geocode/regeo';
  // 高德控制台的 Key 管理页：申请 / 查看「Web 服务」类型的 Key。
  static const String amapKeyUrl = 'https://console.amap.com/dev/key/app';
  // 腾讯位置服务的逆地址解析：location=纬度,经度（和高德反着来），
  // 海外坐标也走这一个接口，见 network/address_url.dart。
  static const String tencentGeocoderUrl =
      'https://apis.map.qq.com/ws/geocoder/v1';
  static const String tencentKeyUrl =
      'https://lbs.qq.com/dev/console/key/manage';
  // 谷歌地理编码：latlng=纬度,经度；Key 要启用 Geocoding API 并绑定结算。
  static const String googleGeocodeUrl =
      'https://maps.googleapis.com/maps/api/geocode/json';
  static const String googleKeyUrl =
      'https://console.cloud.google.com/apis/credentials';
  // OpenCage：q=纬度,经度。
  static const String openCageUrl =
      'https://api.opencagedata.com/geocode/v1/json';
  static const String openCageKeyUrl =
      'https://opencagedata.com/dashboard#api-keys';
  // Geoapify：纬度、经度各一个参数。
  static const String geoapifyReverseUrl =
      'https://api.geoapify.com/v1/geocode/reverse';
  static const String geoapifyKeyUrl = 'https://myprojects.geoapify.com/';
  // Nominatim（OpenStreetMap）：免 Key，但使用条款要求带能识别应用的
  // User-Agent（dart:io 默认的会被直接 403），并且每秒最多一次请求。
  static const String nominatimReverseUrl =
      'https://nominatim.openstreetmap.org/reverse';
  static const String userAgent =
      'OncePower/1.0 (https://github.com/ilgnefz/once_power)';
  // TMDB（影视资料）：按片名搜剧集 / 电影，返回片名、年份、简介、海报。
  // Key 在账户设置的 API 页面申请，用 v3 的 `api_key` 查询参数。
  static const String tmdbHost = 'api.themoviedb.org';
  static const String tmdbSearchTvPath = '/3/search/tv';
  static const String tmdbSearchMoviePath = '/3/search/movie';

  /// 剧集季详情：`/3/tv/{id}/season/{n}`，每集的标题 / 播出日期在这里。
  static const String tmdbTvPath = '/3/tv';
  static const String tmdbPosterUrl = 'https://image.tmdb.org/t/p/w92';
  static const String tmdbKeyUrl = 'https://www.themoviedb.org/settings/api';

  // OMDb（影视资料）：按片名搜（`s=`）或用 IMDb id 查详情（`i=`），Key 走
  // `apikey` 查询参数。免费 key 1000 次/天，季集列表（`Season=`）免费可用，
  // 只有海报 API 需要 Patreon。
  static const String omdbHost = 'www.omdbapi.com';
  static const String omdbKeyUrl = 'https://www.omdbapi.com/apikey.aspx';
  static const String licenseUrl =
      'https://github.com/ilgnefz/once_power?tab=GPL-3.0-1-ov-file';
}
