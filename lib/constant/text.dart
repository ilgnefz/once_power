class AppText {
  static const String appName = 'OncePower';
  static const String gitee = 'https://gitee.com/ilgnefz/once_power';
  static const String github = 'https://github.com/ilgnefz/once_power';
  static const String versionUrl =
      'https://gitee.com/ilgnefz/once_power/raw/master/version.json';
  // static final String githubUrl =
  //     'https://raw.githubusercontent.com/ilgnefz/once_power/master/version.json';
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
  // 海外坐标也走这一个接口，见 core/address.dart。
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
  static const String licenseUrl =
      'https://github.com/ilgnefz/once_power?tab=GPL-3.0-1-ov-file';
}
