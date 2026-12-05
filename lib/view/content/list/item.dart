import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/select.dart';
import 'package:once_power/enmu/app.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/provider/organize.dart';
import 'package:once_power/provider/switch.dart';
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/provider/value.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/widget/base/advance_text/advance_text.dart';
import 'package:once_power/widget/base/checkbox.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:once_power/widget/base/text.dart';
import 'package:once_power/widget/content/tooltip_item.dart';

class ContentListItem extends ConsumerWidget {
  const ContentListItem({super.key, required this.file});

  final FileInfo file;

  /// 与旧值相等时置灰，改动了就用主题色强调。与实例无关，故为 static。
  static Color color(ThemeData theme, bool value) =>
      value ? Colors.grey : theme.colorScheme.primary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // watch 全部放在 build 顶部、无条件执行：Riverpod 靠 build 期间的订阅
    // 决定何时重建，塞进 if 里会导致状态变化后漏重建。
    final bool isOrganize = ref.watch(
      currentModeProvider.select((m) => m.isOrganize),
    );
    final bool isDateMode = ref.watch(isDateModeProvider);
    final bool isSwapLabel = ref.watch(isSwapLabelProvider);
    final (int, int) flexValues = ref.watch(splitValuesProvider);
    // 整理模式：右列显示「点应用后要去的目标文件夹」。用 select 只订阅这条
    // 文件的预览值，别的行变了不会连带重建这一行。
    final String targetFolder = ref.watch(
      organizePreviewProvider.select(
        (Map<String, String> preview) => preview[file.id] ?? '',
      ),
    );

    final ThemeData theme = Theme.of(context);
    final TextStyle textStyle = theme.textTheme.labelLarge!.copyWith(
      fontSize: 13,
    );

    Widget originalLabel = EasyAdvanceText(file.name, style: textStyle);
    // 日期模式隐藏「新名称」列，这一列固定显示原名：不构造用不到的 widget，
    // 也不能套交换开关 —— 否则唯一可见的一列反而显示成了新名。
    Widget newLabel = originalLabel;
    if (!isDateMode) {
      newLabel = isOrganize
          ? EasyAdvanceText(
              // 没进预览表 = 这条文件不搬，显示当前文件夹。
              targetFolder.isEmpty ? file.folder : targetFolder,
              style: textStyle.copyWith(
                color: targetFolder.isEmpty ? null : theme.colorScheme.primary,
              ),
            )
          : EasyAdvanceText(
              file.newName,
              style: textStyle.copyWith(
                color: color(theme, file.name == file.newName),
              ),
            );
      if (isSwapLabel && !isOrganize) {
        (originalLabel, newLabel) = (newLabel, originalLabel);
      }
    }

    return TooltipItem(
      file: file,
      child: SizedBox(
        width: double.infinity,
        height: AppNumber.topHeight,
        child: Row(
          mainAxisSize: .max,
          children: [
            EasyCheckbox(
              checked: file.checked,
              // 走 `checkFiles` 而不是 `updateChecked`：勾选状态是「参不参与
              // 重命名」的开关，只改状态不重算，新名会停在上一轮的结果上 ——
              // 取消勾选后列表还显示着新名，看起来像没生效。
              onChanged: (value) => checkFiles(ref, <String>[file.id], value!),
            ),
            Expanded(flex: flexValues.$1, child: originalLabel),
            SizedBox(width: AppNumber.spaceMedium),
            if (!isDateMode)
              Expanded(
                flex: flexValues.$2,
                child: Padding(
                  padding: .only(right: AppNumber.spaceMedium),
                  child: newLabel,
                ),
              ),
            Container(
              width: AppNumber.topIconWidth,
              padding: .symmetric(horizontal: AppNumber.spaceSmall),
              child: AdvanceText(
                file.newExt,
                style: TextStyle(
                  fontSize: 13,
                  height: 1,
                  color: color(theme, file.ext == file.newExt),
                ),
                maxLines: 2,
                textAlign: .center,
              ),
            ),
            ClickIcon(
              onPressed: () => ref.read(fileListProvider.notifier).remove(file),
              icon: Icons.delete_outline_rounded,
            ),
          ],
        ),
      ),
    );
  }
}
