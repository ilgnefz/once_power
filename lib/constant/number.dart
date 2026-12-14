class AppNumber {
  static const double width = 1000.0;
  static const double height = 600.0;
  static const double titleBarHeight = 32.0;
  static const double titleBarIcon = 12.0;
  static const double titleBarIconWidth = 48.0;

  /// 侧边菜单（左侧 action 面板）的默认宽度。
  static const double actionWidth = 320.0;

  /// 自定义侧边菜单宽度的可设范围：最窄就是默认的 320（再窄面板里的下拉 /
  /// 输入框会挤出去），再宽内容区就没地方看图了。
  static const int actionWidthMin = 320;
  static const int actionWidthMax = 560;

  /// 「窗口 > N」里的 N：窗口宽度超过它才用用户设的面板宽度。
  ///
  /// 1200 是实测挑出来的：窗口默认 1000×600，再宽一点才值得给面板加宽。
  static const double actionWidthBreakpoint = 1200.0;
  static const double bottomBarHeight = 32.0;
  static const double logo = 24.0;
  static const double topHeight = 36.0;
  static const double widgetHeight = 32.0;

  /// CSV 映射表格头 / 单元格行高。
  static const double csvDataHeight = 36.0;
  static const double shortcutWidth = 108.0;
  static const double presetWidth = 160.0;

  /// 网格条目默认宽度；用户可在视图顶部改成下面的任一档或自填。
  /// 实际值由 viewImageWidthProvider 提供，图片解码缓存按它 × 设备像素比算。
  static const double gridCellWidth = 136.0;

  /// 「自定义图片大小」弹窗里的预设宽度。
  static const List<int> imageSizes = [
    136,
    141,
    156,
    174,
    196,
    225,
    263,
    316,
    397,
  ];
  static const double topIconWidth = 40.0;
  static const double dialog = 560.0;
  static const double settingDialog = 720.0;
  static const double settingTab = 152.0;
  // Padding
  static const double padding = 12.0;
  static const double paddingMedium = 8.0;
  static const double paddingSmall = 4.0;
  // Space
  static const double space = 12.0;
  static const double spaceMedium = 8.0;
  static const double spaceSmall = 4.0;
  // Radius
  static const double radius = 8.0;
  static const double radiusSmall = 4.0;
}
