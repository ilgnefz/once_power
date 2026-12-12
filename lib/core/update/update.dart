import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/enmu/app.dart';
import 'package:once_power/enmu/date.dart';
import 'package:once_power/enmu/match.dart';
import 'package:once_power/enmu/organize.dart';
import 'package:once_power/enmu/sort.dart';
import 'package:once_power/enmu/tv.dart';
import 'package:once_power/model/advance.dart';
import 'package:once_power/provider/advance.dart';
import 'package:once_power/provider/csv.dart';
import 'package:once_power/provider/input.dart';
import 'package:once_power/provider/organize.dart';
import 'package:once_power/provider/switch.dart';
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/provider/tv_rule.dart';
import 'package:once_power/provider/upload.dart';
import 'package:once_power/provider/value.dart';

import 'advance.dart';
import 'csv.dart';
import 'normal.dart';
import 'organize.dart';
import 'tv.dart';

/// 重算新名称。扫描结束、参数变化、切换功能页之后都要跑一次。
void updateName(WidgetRef ref) =>
    updateNameBy(ProviderScope.containerOf(ref.context, listen: false));

/// 用 [ProviderContainer] 而不是 [WidgetRef]：防抖定时器里原 widget 可能
/// 已经销毁，容器还活着。
void updateNameBy(ProviderContainer container) {
  if (container.read(cSVDataProvider).isNotEmpty) {
    cSVUpdateNameBy(container);
    return;
  }
  if (container.read(isTVModeProvider)) {
    tvUpdateNameBy(container);
    return;
  }
  switch (container.read(currentModeProvider)) {
    case FunctionMode.replace || FunctionMode.keep:
      normalUpdateBy(container);
    case FunctionMode.advanced:
      advanceUpdateBy(container);
    case FunctionMode.organize:
      organizePreviewBy(container);
  }
}

Timer? _debounce;

/// 面板参数变化后调用：100ms 内合并多次输入，避免每敲一个键就把整张表
/// 重算一遍（几万个文件时这个开销很明显）。
void requestUpdateName(WidgetRef ref) {
  final ProviderContainer container = ProviderScope.containerOf(
    ref.context,
    listen: false,
  );
  _debounce?.cancel();
  _debounce = Timer(
    const Duration(milliseconds: 100),
    () => updateNameBy(container),
  );
}

/// 会影响重命名结果的全部参数。
///
/// 把参数汇总成一个值，UI 只 listen 一次，谁变了都能重算。
typedef RenameParams = ({
  FunctionMode mode,
  // 排序决定分类序号的先后，所以它也算「影响结果的参数」。
  SortType sort,
  bool latinFirst,
  // 高级菜单的内容（增删改哪几条、勾没勾）同样决定结果。
  List<AdvanceMenuModel> advanceMenus,
  String match,
  String modify,
  bool isLength,
  bool ignoreCase,
  Set<ReplaceType> replaceTypes,
  Set<KeepType> keepTypes,
  bool dateRename,
  int dateDigits,
  DateType dateType,
  bool groupByType,
  bool groupByExtension,
  bool extensionRename,
  String extension,
  String prefix,
  int prefixDigits,
  int prefixStart,
  bool swapPrefix,
  // 上传的 txt（按行取用）和「越界是否循环」同样会改变前缀 / 后缀内容。
  List<String> prefixUpload,
  bool cyclePrefix,
  String suffix,
  int suffixDigits,
  int suffixStart,
  bool swapSuffix,
  List<String> suffixUpload,
  bool cycleSuffix,
  // 整理模式的文件夹配置：改了之后要重算「文件 → 目标文件夹」预览。
  OrganizeMode organizeMode,
  String targetFolder,
  Map<String, String> groupFolders,
  Map<String, String> typeFolders,
  // 日期分类的三个设置：文件夹名由它们拼出来，改了同样要重算预览。
  DateType organizeDateType,
  OrganizeDate organizeDateShape,
  OrganizeDateSeparate organizeDateSeparate,
  // 影视模式的命名模板：改了要按新模板重算一组视频的新名字。
  String tvNameTemplate,
  String movieNameTemplate,
  // 季 / 集的写法（`1` / `S01` / `第一季` / `I`）：改名结果里就带着它们。
  TVSeasonFormat seasonFormat,
  TVNumberFormat episodeFormat,
});

final Provider<RenameParams> renameParamsProvider = Provider<RenameParams>(
  (Ref ref) => (
    mode: ref.watch(currentModeProvider),
    sort: ref.watch(currentSortProvider),
    latinFirst: ref.watch(latinFirstProvider),
    advanceMenus: ref.watch(advanceMenuListProvider),
    match: ref.watch(matchProvider),
    modify: ref.watch(modifyProvider),
    isLength: ref.watch(isInputLengthProvider),
    ignoreCase: ref.watch(isIgnoreCaseProvider),
    replaceTypes: ref.watch(selectedReplaceTypeProvider),
    keepTypes: ref.watch(selectedKeepTypeProvider),
    dateRename: ref.watch(isDateRenameProvider),
    dateDigits: ref.watch(dateDigitsProvider),
    dateType: ref.watch(currentDateProvider),
    groupByType: ref.watch(isCaseTypeProvider),
    groupByExtension: ref.watch(isCaseExtensionProvider),
    extensionRename: ref.watch(isModifyExtensionProvider),
    extension: ref.watch(extensionProvider),
    prefix: ref.watch(prefixProvider),
    prefixDigits: ref.watch(prefixDigitsProvider),
    prefixStart: ref.watch(prefixStartProvider),
    swapPrefix: ref.watch(isSwapPrefixProvider),
    prefixUpload:
        ref.watch(prefixUploadMarkProvider)?.items ?? const <String>[],
    cyclePrefix: ref.watch(isCyclePrefixProvider),
    suffix: ref.watch(suffixProvider),
    suffixDigits: ref.watch(suffixDigitsProvider),
    suffixStart: ref.watch(suffixStartProvider),
    swapSuffix: ref.watch(isSwapSuffixProvider),
    suffixUpload:
        ref.watch(suffixUploadMarkProvider)?.items ?? const <String>[],
    cycleSuffix: ref.watch(isCycleSuffixProvider),
    organizeMode: ref.watch(currentOrganizeProvider),
    targetFolder: ref.watch(targetFolderProvider),
    groupFolders: ref.watch(groupFoldersProvider),
    typeFolders: ref.watch(typeFoldersProvider),
    organizeDateType: ref.watch(organizeDateTypeProvider),
    organizeDateShape: ref.watch(organizeDateShapeProvider),
    organizeDateSeparate: ref.watch(organizeDateSeparatorProvider),
    tvNameTemplate: ref.watch(tvNameTemplateProvider),
    movieNameTemplate: ref.watch(movieNameTemplateProvider),
    seasonFormat: ref.watch(seasonFormatProvider),
    episodeFormat: ref.watch(episodeFormatProvider),
  ),
);
