import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_dropdown/flutter_dropdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/widget/base/dropdown.dart';
import 'package:once_power/widget/base/hover.dart';
import 'package:once_power/widget/base/icon.dart';

/// 筛选菜单。
///
/// 每一项都是**动作项**（`AnchoredDropdownItem.action`）：各自带 `onTap`，
/// 没有「选中值」这回事 —— 所以不用给列表编值类型，也不用给每一项编一个占位
/// 值。多选筛选把 `closeOnTap` 设成 false，点完面板不收起，可以连着切几个
/// 条件；要显示当前是否生效，把带勾的行内容放进 `child`（动作项不参与选中态，
/// 勾由自己画）。
class TopFilter extends ConsumerWidget {
  const TopFilter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return EasyAnchoredDropdown(
      textStyle: Theme.of(context).textTheme.bodySmall,
      items: [
        AnchoredDropdownItem.action(
          label: context.tr(AppL10n.removeUnchecked),
          closeOnTap: false,
          color: Colors.red,
          onTap: (BuildContext context) {
            // 具体筛选条件接这里：改筛选状态即可，面板不会收起。
          },
        ),
        AnchoredDropdownItem.action(
          label: context.tr(AppL10n.removeChecked),
          closeOnTap: false,
          color: Colors.red,
          onTap: (BuildContext context) {
            // 具体筛选条件接这里：改筛选状态即可，面板不会收起。
          },
        ),
        AnchoredDropdownItem.action(
          label: context.tr(AppL10n.invertSelection),
          closeOnTap: false,
          color: Theme.of(context).colorScheme.primary,
          onTap: (BuildContext context) {
            // 具体筛选条件接这里：改筛选状态即可，面板不会收起。
          },
        ),
        AnchoredDropdownItem.action(
          label: context.tr(AppL10n.conditionFilter),
          closeOnTap: false,
          color: Theme.of(context).colorScheme.primary,
          onTap: (BuildContext context) {
            // 具体筛选条件接这里：改筛选状态即可，面板不会收起。
          },
        ),
      ],
      child: Container(
        width: AppNumber.topIconWidth,
        height: 28.0,
        alignment: .center,
        child: HoverBox(
          width: 28.0,
          height: 28.0,
          borderRadius: .circular(14.0),
          child: BaseIcon(icon: Icons.filter_list_alt, size: 20),
        ),
      ),
    );
  }
}
