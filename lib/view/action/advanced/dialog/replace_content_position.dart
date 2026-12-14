import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/enmu/advance.dart';
import 'package:once_power/view/action/advanced/dialog/match_content.dart';
import 'package:once_power/view/action/advanced/dialog/match_position.dart';
import 'package:once_power/widget/action/dialog_item.dart';

/// 替换弹窗的内容 / 位置两组：第几个、自身 / 前面 / 后面。
///
/// 从 `replace_input.dart` 的 ReplaceInputGroup 里拆出来的，参数只留这一组
/// 自己用到的。
class ReplaceContentPositionGroup extends StatelessWidget {
  const ReplaceContentPositionGroup({
    super.key,
    required this.selected,
    required this.content,
    required this.onContentChanged,
    required this.number,
    required this.onNumberChanged,
    required this.position,
    required this.onPositionChanged,
    required this.front,
    required this.onFrontChanged,
    required this.behind,
    required this.onBehindChanged,
  });

  final bool selected;
  final MatchContent content;
  final void Function(MatchContent) onContentChanged;
  final int number;
  final void Function(int) onNumberChanged;
  final MatchPosition position;
  final void Function(MatchPosition) onPositionChanged;
  final int front;
  final void Function(int) onFrontChanged;
  final int behind;
  final void Function(int) onBehindChanged;

  @override
  Widget build(BuildContext context) {
    return SelectedBox(
      selected: selected,
      child: Column(
        crossAxisAlignment: .start,
        spacing: AppNumber.spaceMedium,
        children: [
          MatchContentGroup(
            content: content,
            onChanged: onContentChanged,
            number: number,
            onNumberChanged: onNumberChanged,
          ),
          MatchPositionGroup(
            position: position,
            onChanged: onPositionChanged,
            front: front,
            onFrontChanged: onFrontChanged,
            behind: behind,
            onBehindChanged: onBehindChanged,
          ),
        ],
      ),
    );
  }
}
