import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/model/date.dart';
import 'package:once_power/provider/date.dart';
import 'package:once_power/widget/base/checkbox.dart';

class MenuGroup extends StatelessWidget {
  const MenuGroup({super.key, required this.property, required this.provider});

  final DateProperty property;
  final FileDateProperty provider;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: AppNumber.spaceMedium,
        right: AppNumber.padding,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          EasyCheckbox(
            checked: property.fullReplace,
            label: context.tr(AppL10n.dateFullReplace),
            onChanged: (value) => provider.update(
              property.copyWith(fullReplace: value ?? false),
            ),
          ),
          EasyCheckbox(
            checked: property.selfAdjust,
            label: context.tr(AppL10n.dateSelf),
            onChanged: (value) => provider.update(
              property.copyWith(selfAdjust: value ?? false),
            ),
          ),
        ],
      ),
    );
  }
}
