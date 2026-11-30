import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_dropdown/flutter_dropdown.dart' show TextDropdownItem;
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/enmu/date.dart';
import 'package:once_power/model/date.dart';
import 'package:once_power/provider/date.dart';
import 'package:once_power/widget/action/number_input.dart';
import 'package:once_power/widget/base/dropdown.dart';
import 'package:once_power/widget/base/text.dart';

class IntervalGroup extends StatelessWidget {
  const IntervalGroup({
    super.key,
    required this.property,
    required this.provider,
  });

  final DateProperty property;
  final FileDateProperty provider;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppNumber.padding),
      child: Row(
        spacing: AppNumber.spaceSmall,
        children: [
          BaseText('${context.tr(AppL10n.dateInterval)}:'),
          EasyTextDropdown<DateDiffType>(
            value: property.diffType,
            width: 72.0,
            items: <DateDiffType>[
              DateDiffType.add,
              DateDiffType.sub,
            ].map((e) => TextDropdownItem(e, label: e.label)).toList(),
            onChanged: (value) =>
                provider.update(property.copyWith(diffType: value)),
          ),
          Expanded(
            child: NumberInput(
              value: property.interval,
              onChanged: (value) =>
                  provider.update(property.copyWith(interval: value)),
            ),
          ),
          EasyTextDropdown<DateTimeUnit>(
            value: property.dateUnit,
            width: 72.0,
            items: DateTimeUnit.values
                .map((e) => TextDropdownItem(e, label: e.label))
                .toList(),
            onChanged: (value) =>
                provider.update(property.copyWith(dateUnit: value)),
          ),
        ],
      ),
    );
  }
}
