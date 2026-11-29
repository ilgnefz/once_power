import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/core/rename.dart';
import 'package:once_power/provider/undo.dart';
import 'package:once_power/widget/bottom/icon.dart';

/// 撤销上一次重命名。
///
/// 没有任何「改过名」的记录时不出现：这个按钮点了没反应，摆在底部只会让人
/// 猜它是不是坏了。记录由 [originPathsProvider] 维护 —— 改名成功后写入、
/// 撤销成功或文件被移出列表后删除，撤到一条不剩就自己消失。
class UndoButton extends ConsumerWidget {
  const UndoButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(originPathsProvider).isEmpty) {
      return const SizedBox.shrink();
    }
    return BottomClickIcon(
      tip: context.tr(AppL10n.undo),
      icon: Icons.undo,
      onPressed: () => rename(ref, isUndo: true),
    );
  }
}
