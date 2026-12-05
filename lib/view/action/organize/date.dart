import 'package:flutter_dropdown/flutter_dropdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/enmu/date.dart';
import 'package:once_power/enmu/organize.dart';
import 'package:once_power/provider/organize.dart';
import 'package:once_power/widget/base/dropdown.dart';

/// 日期分类的三个下拉。
///
/// 值直接读写 provider（不再各自 setState + 写存档），这样改了之后
/// `renameParamsProvider` 会变，整理模式的预览跟着重算。
class DateGroup extends ConsumerWidget {
  const DateGroup({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Localizations.localeOf(context);
    final DateType dateType = ref.watch(organizeDateTypeProvider);
    final OrganizeDate organizeDate = ref.watch(organizeDateShapeProvider);
    final OrganizeDateSeparate organizeDateSeparate = ref.watch(
      organizeDateSeparatorProvider,
    );
    return Padding(
      padding: const .symmetric(horizontal: AppNumber.padding),
      child: Row(
        spacing: AppNumber.spaceSmall,
        children: [
          EasyTextDropdown<DateType>(
            value: dateType,
            items: organizeDateTypes
                .map((e) => TextDropdownItem(e, label: e.label))
                .toList(),
            onChanged: (value) =>
                ref.read(organizeDateTypeProvider.notifier).update(value),
            width: 104,
          ),
          EasyTextDropdown<OrganizeDate>(
            value: organizeDate,
            items: OrganizeDate.values
                .map((e) => TextDropdownItem(e, label: e.label))
                .toList(),
            onChanged: (value) =>
                ref.read(organizeDateShapeProvider.notifier).update(value),
            width: 88,
          ),
          EasyTextDropdown<OrganizeDateSeparate>(
            value: organizeDateSeparate,
            items: OrganizeDateSeparate.values
                .map((e) => TextDropdownItem(e, label: e.label))
                .toList(),
            onChanged: (value) =>
                ref.read(organizeDateSeparatorProvider.notifier).update(value),
            width: 96,
          ),
        ],
      ),
    );
  }
}
