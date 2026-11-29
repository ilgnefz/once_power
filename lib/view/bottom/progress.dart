import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/provider/elapsed.dart';
import 'package:once_power/provider/scan.dart';
import 'package:once_power/widget/base/text.dart';

/// 底部状态：「添加 N  处理 M  用时 x.xx s」。
///
/// 添加 = 用户拖入/选择的条目数（文件夹算 1 个），处理 = 实际解析的条数：
/// 拖入 1 个含 6 张图的文件夹是「添加 1 处理 6」，文件夹本身作为一条处理时是「添加 1 处理 1」。
/// 用时来自 [Elapsed]：扫描、重命名、撤销谁在跑就算谁的，跑完定格。
class ProgressButton extends ConsumerWidget {
  const ProgressButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ScanState scan = ref.watch(scanProvider);
    final Duration elapsed = ref.watch(elapsedProvider);
    return BaseText(
      '${context.tr(AppL10n.added)} ${scan.added}  '
      '${context.tr(AppL10n.processed)} ${scan.done}  '
      '${context.tr(AppL10n.time)}: '
      '${(elapsed.inMilliseconds / 1000).toStringAsFixed(2)}s',
      fontSize: 13,
      color: Theme.of(context).iconTheme.color,
    );
  }
}
