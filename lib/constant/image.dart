class AppImages {
  static const String basePath = 'assets/images/';

  // 列表加载中 / 出错时的占位 GIF。
  // TODO: 更改删除
  static const String loading = '${basePath}loading.gif';
  // TODO: 更改删除
  static const String error = '${basePath}error.gif';

  // Dart 里不引用，但别删：Linux 的窗口图标（linux/runner/my_application.cc）
  // 和打包图标（linux/packaging/*/make_config.yaml）都按这个路径读。
  static const String logo = '${basePath}logo.png';
}
