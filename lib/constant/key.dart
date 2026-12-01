class AppKeys {
  static const String addFolder = 'addFolder';
  static const String addSelf = 'addSelf';
  static const String addSubfolder = 'addSubfolder';
  // 地图服务商（高德 / 腾讯 / 谷歌 / OpenCage / Geoapify…）与各自的 Key，
  // 以及所有服务商共用的「坐标 → 地址」缓存（JSON）。
  static const String mapService = 'mapService';
  static const String amapKey = 'amapKey';
  static const String tencentKey = 'tencentKey';
  static const String googleKey = 'googleKey';
  static const String openCageKey = 'openCageKey';
  static const String geoapifyKey = 'geoapifyKey';
  // 旧版本把「坐标 → 地址」缓存存在这里（JSON 字符串）。现在改存软件目录
  // 的 `caches/address.json`，这个键只留着给老用户迁移一次。
  static const String amapAddress = 'amapAddress';
  // 高级菜单与预设。不复用旧版的键：枚举项顺序改过，旧存档的 index 会错位。
  static const String advanceMenus = 'advanceMenus';
  static const String advancePresets = 'advancePresets';
  static const String append = 'append';
  static const String autoRename = 'autoRename';
  static const String autoRenameNum = 'autoRenameNum';
  static const String autoRenamePrefix = 'autoRenamePrefix';
  static const String autoRenameSuffix = 'autoRenameSuffix';
  static const String autoRun = 'autoRun';
  static const String cancelRename = 'cancelRename';
  static const String caseExtension = 'caseExtension';
  static const String caseType = 'caseType';
  static const String contextMenu = 'contextMenu';
  static const String csvMode = 'csvMode';
  static const String darkBackgroundColor = 'darkBackgroundColor';
  static const String darkColor = 'darkColor';
  static const String darkComponentSurfaceColor = 'darkComponentSurfaceColor';
  static const String darkContainerSurfaceColor = 'darkContainerSurfaceColor';
  static const String darkIconColor = 'darkIconColor';
  static const String darkOutlineColor = 'darkOutlineColor';
  static const String date = 'date';
  static const String dateDigits = 'dateDigits';
  static const String dateMode = 'dateMode';
  static const String extension = 'extension';
  // 用户用过的组名。右键菜单的「设置组」和编辑组弹窗都从它读。
  static const String groupList = 'groupList';
  static const String ignoreCase = 'ignoreCase';
  static const String isCyclePrefix = 'isCyclePrefix';
  static const String isCycleSuffix = 'isCycleSuffix';
  static const String isDarkSync = 'isDarkSync';
  static const String isDarkTransparent = 'isDarkTransparent';
  static const String isDateRename = 'isDateRename';
  static const String isEllipsisMiddle = 'isEllipsisMiddle';
  static const String isHiddenUnit = 'isHiddenUnit';
  static const String isLightSync = 'isLightSync';
  static const String isLightTransparent = 'isLightTransparent';
  static const String isModifyExtension = 'isModifyExtension';
  static const String isSwapPrefix = 'isSwapPrefix';
  static const String isSwapSuffix = 'isSwapSuffix';
  static const String language = 'language';
  static const String latinFirst = 'latinFirst';
  static const String length = 'length';
  static const String lightBackgroundColor = 'lightBackgroundColor';
  static const String lightColor = 'lightColor';
  static const String lightComponentSurfaceColor = 'lightComponentSurfaceColor';
  static const String lightContainerSurfaceColor = 'lightContainerSurfaceColor';
  static const String lightIconColor = 'lightIconColor';
  static const String lightOutlineColor = 'lightOutlineColor';
  static const String match = 'match';
  static const String matchType = 'matchType';
  static const String maximize = 'maximize';
  static const String mode = 'mode';
  static const String modify = 'modify';
  static const String organize = 'organize';
  static const String organizeDate = 'organizeDate';
  static const String organizeDateType = 'organizeDateType';
  static const String organizeDateSeparate = 'organizeDateSeparate';
  // 整理用的三个目标：普通模式的目标文件夹、组名 → 文件夹、文件类型 → 文件夹。
  // 后两个存成 JSON 映射（见 StorageService.getStringMap）。
  static const String targetFolder = 'targetFolder';
  static const String groupFolder = 'groupFolder';
  static const String typeFolder = 'typeFolder';
  static const String position = 'position';
  static const String presetName = 'presetName';
  static const String prefix = 'prefix';
  static const String prefixDigits = 'prefixDigits';
  static const String prefixStart = 'prefixStart';
  static const String reverseType = 'reverseType';
  static const String ruleDate = 'ruleDate';
  static const String ruleDateSeparator = 'ruleDateSeparator';
  static const String save = 'save';
  static const String saveLog = 'saveLog';
  static const String sendNotification = 'sendNotification';
  static const String size = 'size';
  static const String sort = 'sort';
  static const String suffix = 'suffix';
  static const String suffixDigits = 'suffixDigits';
  static const String suffixStart = 'suffixStart';
  static const String swapLabel = 'swapLabel';
  // 视频封面截取时间（秒）。改完要让已有视频重出封面，见 core/thumbnail.dart。
  static const String thumbnailTime = 'thumbnailTime';
  static const String theme = 'theme';
  static const String tvMode = 'tvMode';
  static const String viewMode = 'viewMode';
  /*---------- Group ----------*/
  static const String image = 'image';
  static const String video = 'video';
  static const String document = 'document';
  static const String audio = 'audio';
  static const String folder = 'folder';
  static const String archive = 'archive';
  static const String other = 'other';
}
