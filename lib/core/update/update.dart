import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/enmu/app.dart';
import 'package:once_power/enmu/date.dart';
import 'package:once_power/enmu/match.dart';
import 'package:once_power/enmu/sort.dart';
import 'package:once_power/model/advance.dart';
import 'package:once_power/provider/advance.dart';
import 'package:once_power/provider/csv.dart';
import 'package:once_power/provider/input.dart';
import 'package:once_power/provider/switch.dart';
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/provider/value.dart';

import 'advance.dart';
import 'csv.dart';
import 'normal.dart';
import 'tv.dart';

/// 重算新名称。扫描结束、参数变化、切换功能页之后都要跑一次。
void updateName(WidgetRef ref) =>
    updateNameBy(ProviderScope.containerOf(ref.context, listen: false));

/// 用 [ProviderContainer] 而不是 [WidgetRef]：防抖定时器里原 widget 可能
/// 已经销毁，容器还活着。
void updateNameBy(ProviderContainer container) {
  // CSV 数据一旦载入，改名就只按映射表算（对齐旧版 update.dart 的首行判断）。
  // 否则后续参数变化会把 CSV 重算结果覆盖成普通规则的结果。
  if (container.read(cSVDataProvider).isNotEmpty) {
    cSVUpdateNameBy(container);
    return;
  }
  // 影视模式有自己的一套取名规则（剧名 + 集数 + 集名 / 电影名 + 年份），
  // 不走下面的替换 / 保留 / 高级规则。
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
      // TODO: 整理模式的重命名还没接上。
      break;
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
/// 旧版是在每个输入框 / 开关的回调里各自 `Debounce.run(() => 重算)`，
/// 漏掉一个控件（比如只加了日期开关忘了日期位数）结果就不会刷新。
/// 这里把参数汇总成一个值，UI 只 listen 一次，谁变了都能重算。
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
  String suffix,
  int suffixDigits,
  int suffixStart,
  bool swapSuffix,
});

final Provider<RenameParams> renameParamsProvider = Provider<RenameParams>((
  Ref ref,
) {
  return (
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
    suffix: ref.watch(suffixProvider),
    suffixDigits: ref.watch(suffixDigitsProvider),
    suffixStart: ref.watch(suffixStartProvider),
    swapSuffix: ref.watch(isSwapSuffixProvider),
  );
});
