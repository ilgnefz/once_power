class AppKeys {
  static const String addFolder = 'addFolder';

  /// 侧边菜单（左侧 action 面板）的宽度，以及它什么时候生效
  /// （「一直」/「窗口 > N」，存枚举下标）。
  static const String actionWidth = 'actionWidth';
  static const String actionWidthMode = 'actionWidthMode';

  /// 新扫描到的文件排在列表前面（默认 false = 排在后面）。
  static const String addFirst = 'addFirst';

  /// 是否把 .lnk 快捷方式也纳入扫描（默认 false = 继续过滤）。
  static const String keepLnk = 'keepLnk';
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
  // 网格条目宽度：图片显示大小、解码缓存都跟着它走。
  static const String imageWidth = 'imageWidth';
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
  // 列表左右两栏的分割比例：存左侧占的万分之一万（5000 = 一半），右侧是
  // 10000 减它。会话键，不在 [settingKeys] 里：底部的「保存」关着时下次启动
  // 会被清掉，回到 1:1（见 AppConfig._resetUnlessSaved）。
  static const String splitValues = 'splitValues';
  // 使用统计：共处理过的不同文件数（按路径去重），以及三类操作各处理了多少个。
  static const String statFiles = 'statFiles';
  static const String statRename = 'statRename';
  static const String statOrganize = 'statOrganize';
  static const String statDate = 'statDate';
  static const String suffix = 'suffix';
  static const String suffixDigits = 'suffixDigits';
  static const String suffixStart = 'suffixStart';
  static const String swapLabel = 'swapLabel';
  // 视频封面截取时间（秒）。改完要让已有视频重出封面，见 core/thumbnail.dart。
  static const String thumbnailTime = 'thumbnailTime';
  static const String theme = 'theme';
  static const String tvMode = 'tvMode';
  // 影视资料的来源（目前只有 TMDB）、它的 Key，以及查询用的语言偏好。
  // 语言和界面语言分开存：界面中文、想查日文原名是正常需求。
  static const String tvInfoSource = 'tvInfoSource';
  static const String tvLanguage = 'tvLanguage';

  /// 影视资料查询缓存：`缓存键 -> 候选列表` 的一个 JSON 对象。
  static const String tvInfoCache = 'tvInfoCache';

  /// 影视详情缓存：`缓存键 -> 标题/类型/季/集/日期/年份` 的一个 JSON 对象。
  static const String tvInfoDetailCache = 'tvInfoDetailCache';
  // 影视改名模板：剧集 / 番剧、电影各一份；空串 = 用默认写法。
  static const String tvNameTemplate = 'tvNameTemplate';
  static const String movieNameTemplate = 'movieNameTemplate';
  // 季 / 集写进文件名时的样式（存枚举下标，见 enmu/tv.dart 的 TVNumberFormat）。
  static const String seasonFormat = 'seasonFormat';
  static const String episodeFormat = 'episodeFormat';
  static const String tmdbKey = 'tmdbKey';
  static const String omdbKey = 'omdbKey';
  static const String viewMode = 'viewMode';
  // 上次关窗时的窗口矩形，存成 `x,y,宽,高` 的字符串。是否套用由上面三个
  // 开关（size / position / maximize）决定，见 service/window.dart。
  static const String windowBounds = 'windowBounds';
  /*---------- Group ----------*/
  static const String image = 'image';
  static const String video = 'video';
  static const String document = 'document';
  static const String audio = 'audio';
  static const String folder = 'folder';
  static const String archive = 'archive';
  static const String other = 'other';

  /*---------- 持久化白名单 ----------*/

  /// 「设置」里能改的键：窗口、语言、外观、规则、日志、地图、影视资料、预设。
  ///
  /// 底部「保存」关掉时，启动只留这些键，其余一律当上次的工作状态清掉 ——
  /// 上次扫的目录、分组、改名规则、整理目标都不该带到下一次。
  /// 网络查询的缓存是例外：那是从 TMDB / 地图花请求换来的本地副本，和设置项
  /// 一样留着，重启后再查一次不用重新烧额度（地址缓存落在文件里，不受此列影响）。
  /// 反着列（白名单）而不是列一份会话键，是因为存档里的会话键比设置项多得多。
  ///
  /// **新增设置项时记得把键加进来**：漏了就变成「选项不记，下次启动又回到
  /// 默认值」。只在影视面板 / 主界面里用的（模板、视图模式、排序）不算设置，
  /// 按约定会被清掉。
  static const Set<String> settingKeys = <String>{
    // 保存开关本身：清掉就永远打不开了。
    save,

    /*----- 通用 -----*/
    size,
    position,
    maximize,
    windowBounds,
    contextMenu,
    sendNotification,
    language,
    imageWidth,
    actionWidth,
    actionWidthMode,

    /*----- 外观 -----*/
    theme,
    lightColor,
    darkColor,
    lightBackgroundColor,
    darkBackgroundColor,
    lightComponentSurfaceColor,
    darkComponentSurfaceColor,
    lightContainerSurfaceColor,
    darkContainerSurfaceColor,
    lightIconColor,
    darkIconColor,
    lightOutlineColor,
    darkOutlineColor,
    isLightSync,
    isDarkSync,
    isLightTransparent,
    isDarkTransparent,

    /*----- 规则 -----*/
    addSelf,
    addFirst,
    keepLnk,
    swapLabel,
    isHiddenUnit,
    isEllipsisMiddle,
    latinFirst,
    ruleDate,
    ruleDateSeparator,
    thumbnailTime,
    seasonFormat,
    episodeFormat,
    cancelRename,
    autoRename,
    autoRenamePrefix,
    autoRenameNum,
    autoRenameSuffix,

    /*----- 日志：开关 + 累计统计（统计就显示在日志页顶部） -----*/
    saveLog,
    statFiles,
    statRename,
    statOrganize,
    statDate,

    /*----- 高级预设：用户保存下来的预设，关掉「保存」也别丢 -----*/
    advancePresets,

    /*----- 地图 -----*/
    mapService,
    amapKey,
    tencentKey,
    googleKey,
    openCageKey,
    geoapifyKey,

    /*----- 影视资料 -----*/
    tvInfoSource,
    tmdbKey,
    omdbKey,
    tvLanguage,
    // 查询结果缓存：不是「上次的工作状态」，是花钱/花额度换来的本地副本，
    // 关掉「保存」也得留着，否则每次重启都要重新请求一遍。
    tvInfoCache,
    tvInfoDetailCache,
  };
}
