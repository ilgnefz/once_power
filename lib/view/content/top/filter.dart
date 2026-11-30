import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_dropdown/flutter_dropdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/dialog.dart';
import 'package:once_power/core/filter.dart';
import 'package:once_power/core/group.dart' show typeName;
import 'package:once_power/provider/file.dart';
import 'package:once_power/provider/list.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/widget/base/checkbox.dart';
import 'package:once_power/widget/base/dropdown.dart';
import 'package:once_power/widget/base/hover.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:once_power/widget/base/text.dart';

/// 筛选菜单。
///
/// 每一项都是**动作项**（`AnchoredDropdownItem.action`）：各自带 `onTap`，
/// 没有「选中值」这回事。多选筛选把 `closeOnTap` 设成 false，点完面板不
/// 收起，可以连着切几个条件。
///
/// 类型那几行的勾不是画在条目上的选中态，而是自己的一块 [EasyCheckbox]：
/// 外面套一层 `Consumer` 盯列表，勾选一变就重画，所以点整行、点复选框、
/// 用别的入口改了勾选，看到的都是同一份状态。复选框本身包在
/// `IgnorePointer` 里 —— 手势统一交给条目，不然点复选框会被「复选框 + 条目」
/// 各算一次，等于没切换。
class TopFilter extends ConsumerWidget {
  const TopFilter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Color primary = Theme.of(context).colorScheme.primary;
    final Map<FileType, int> counts = ref.watch(typeCountsProvider);
    return EasyAnchoredDropdown(
      textStyle: Theme.of(context).textTheme.bodySmall,
      items: [
        AnchoredDropdownItem.action(
          label: context.tr(AppL10n.removeUnchecked),
          color: Colors.red,
          onTap: (_) => removeUnchecked(ref),
        ),
        AnchoredDropdownItem.action(
          label: context.tr(AppL10n.removeChecked),
          color: Colors.red,
          onTap: (_) => removeChecked(ref),
        ),
        // 只列列表里真有的类型，按第一次出现的先后排。
        for (final FileType type in counts.keys)
          AnchoredDropdownItem.action(
            closeOnTap: false,
            onTap: (_) => toggleType(ref, type),
            child: _TypeRow(type: type),
          ),
        AnchoredDropdownItem.action(
          label: context.tr(AppL10n.filterExtension),
          color: primary,
          onTap: (BuildContext context) => showFilterDetailView(context),
        ),
        AnchoredDropdownItem.action(
          label: context.tr(AppL10n.filterFolder),
          color: primary,
          onTap: (BuildContext context) =>
              showFilterDetailView(context, isFolder: true),
        ),
        AnchoredDropdownItem.action(
          label: context.tr(AppL10n.invertSelection),
          color: primary,
          onTap: (_) => invertChecked(ref),
        ),
        AnchoredDropdownItem.action(
          label: context.tr(AppL10n.conditionFilter),
          color: primary,
          onTap: (BuildContext context) => showFilterRuleView(context),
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

/// 「图片 (12)」这一行：勾选状态和数量都直接读列表，不缓存。
///
/// 字号和方块都跟着菜单走小一号：菜单项是 13 号字，这里再用 14 号、18 方块
/// 会明显比上下几行粗一圈。方块用 [EasyCheckbox.size] 收到 16，顺带把那
/// 7px 的点击热区去掉，和左边对齐。
class _TypeRow extends ConsumerWidget {
  const _TypeRow({required this.type});

  final FileType type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<FileInfo> files = ref.watch(fileListProvider);
    final int count = files
        .where((FileInfo file) => file.fileType == type)
        .length;
    return IgnorePointer(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        // 默认的复选框自带 7px 右侧空白，收到 16 之后得自己补一段，
        // 不然文字会贴着方块。
        spacing: 6.0,
        children: [
          EasyCheckbox(
            checked: allChecked(
              files.where((FileInfo file) => file.fileType == type),
            ),
            size: 16.0,
            // 手势由外层的条目接管，这里只负责显示。
            onChanged: (_) {},
          ),
          BaseText('${typeName(type)} ($count)', fontSize: 13.0),
        ],
      ),
    );
  }
}
