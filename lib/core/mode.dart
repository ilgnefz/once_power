import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/core/notification.dart';
import 'package:once_power/provider/csv.dart';
import 'package:once_power/provider/toggle.dart';

/// CSV 改名、影视模式、修改文件日期三者互斥。
///
/// 三个功能改的是同一件事 —— 新名字从哪来：CSV 用上传的映射表、影视用自己
/// 的规则、修改日期直接改时间戳。同时开着只会互相盖掉（CSV 的数据优先级
/// 最高，面板上亮的却可能是另两个），所以进入其中一种之前先把另外两种关掉。
///
/// 这里是「关掉别人」而不是「拒绝自己」：旧版遇到冲突是弹一句「当前模式不
/// 支持」把人挡回去，但 CSV 一旦上传就没有退出入口（那个按钮只能再传一次），
/// 用户会被卡在 CSV 模式下出不来。
///
/// 调用方负责自己那一步（置位 / 加载数据 / 过滤文件），这里只管别的模式。

/// 切到 CSV 改名：关掉影视模式与修改日期。
void switchToCSV(WidgetRef ref) {
  exitTVMode(ref);
  exitDateMode(ref);
}

/// 切到影视模式：关掉修改日期与 CSV 改名。
void switchToTV(WidgetRef ref) {
  exitDateMode(ref);
  exitCSVMode(ref);
}

/// 切到修改文件日期：关掉影视模式与 CSV 改名。
void switchToDate(WidgetRef ref) {
  exitTVMode(ref);
  exitCSVMode(ref);
}

void exitTVMode(WidgetRef ref) =>
    ref.read(isTVModeProvider.notifier).update(false);

void exitDateMode(WidgetRef ref) =>
    ref.read(isDateModeProvider.notifier).update(false);

/// 退出 CSV 模式，连映射表一起清掉。
///
/// 清之前没有任何确认步骤，所以必须提示一句：映射表是用户传上来的，静默
/// 丢掉会让人以为下次切回来还能接着用。
void exitCSVMode(WidgetRef ref) {
  if (ref.read(cSVDataProvider).isEmpty) return;
  ref.read(cSVDataProvider.notifier).clear();
  showCSVExitNotification();
}
