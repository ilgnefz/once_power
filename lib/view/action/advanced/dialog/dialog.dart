import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/enmu/preset.dart';
import 'package:once_power/model/advance.dart';
import 'package:once_power/widget/action/dot.dart';
import 'package:once_power/widget/base/dialog.dart';
import 'package:once_power/widget/base/text.dart';

import 'add.dart';
import 'delete.dart';
import 'replace.dart';

class AdvanceActionDialog extends StatefulWidget {
  const AdvanceActionDialog(this.action, {super.key, this.menu});

  final PresetAction action;

  /// 有值时是「编辑已有菜单」：弹窗会预填它的内容，确认后原地更新。
  /// 类型跟着这条菜单固定，编辑态不显示切换圆点，底部也只留「确认并关闭」。
  final AdvanceMenuModel? menu;

  @override
  State<AdvanceActionDialog> createState() => _AdvanceActionDialogState();
}

class _AdvanceActionDialogState extends State<AdvanceActionDialog> {
  late PresetAction action;
  final double titleHeight = 24, dotHeight = 12;

  @override
  void initState() {
    action = widget.action;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    // 编辑态类型已经确定：不显示圆点，也不占那行高度。
    final bool editing = widget.menu != null;
    return BaseDialog(
      width: AppNumber.dialog,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double verticalPadding = AppNumber.padding;
          final double fixedHeight =
              titleHeight + (editing ? 0 : dotHeight) + AppNumber.spaceMedium;
          final double headerHeight = verticalPadding * 2 + fixedHeight;
          final double bodyMaxHeight = (constraints.maxHeight - headerHeight)
              .clamp(0.0, double.infinity)
              .toDouble();
          return Padding(
            padding: .symmetric(vertical: verticalPadding),
            child: Column(
              crossAxisAlignment: .center,
              mainAxisSize: .min,
              children: [
                SizedBox(
                  height: titleHeight,
                  child: BaseText(action.title, fontSize: 16),
                ),
                if (!editing)
                  SizedBox(
                    height: dotHeight,
                    child: Row(
                      mainAxisAlignment: .center,
                      spacing: AppNumber.spaceSmall,
                      children: PresetAction.values.map((e) {
                        return DialogDot(
                          selected: action == e,
                          onTap: () => setState(() => action = e),
                        );
                      }).toList(),
                    ),
                  ),
                const SizedBox(height: AppNumber.spaceMedium),
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: bodyMaxHeight),
                  child: AnimatedSize(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.ease,
                    alignment: Alignment.topCenter,
                    child: switch (action) {
                      PresetAction.delete => DeleteDialog(
                        menu: widget.menu is AdvanceMenuDelete
                            ? widget.menu as AdvanceMenuDelete
                            : null,
                      ),
                      PresetAction.add => AddDialog(
                        menu: widget.menu is AdvanceMenuAdd
                            ? widget.menu as AdvanceMenuAdd
                            : null,
                      ),
                      PresetAction.replace => ReplaceDialog(
                        menu: widget.menu is AdvanceMenuReplace
                            ? widget.menu as AdvanceMenuReplace
                            : null,
                      ),
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
