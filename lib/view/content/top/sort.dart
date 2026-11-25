import 'package:flutter_dropdown/flutter_dropdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/enmu/sort.dart';
import 'package:once_power/provider/switch.dart';
import 'package:once_power/widget/base/dropdown.dart';
import 'package:once_power/widget/base/hover.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:once_power/widget/base/text.dart';

class TopSort extends ConsumerWidget {
  const TopSort({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return EasyAnchoredDropdown<SortType>(
      value: ref.watch(currentSortProvider),
      textStyle: Theme.of(context).textTheme.bodySmall,
      items: SortType.values.map((e) {
        return AnchoredDropdownItem(
          e,
          child: Row(
            mainAxisSize: .min,
            crossAxisAlignment: .center,
            spacing: AppNumber.spaceSmall,
            children: [
              BaseIcon(svg: e.icon, size: 18),
              BaseText(e.label, fontSize: 13),
            ],
          ),
        );
      }).toList(),
      onChanged: ref.read(currentSortProvider.notifier).update,
      child: HoverBox(
        width: 28.0,
        height: 28.0,
        borderRadius: .circular(14.0),
        child: BaseIcon(svg: ref.watch(currentSortProvider).icon, size: 18),
      ),
    );
  }
}
