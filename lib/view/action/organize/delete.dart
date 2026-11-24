import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/widget/base/button.dart';

class DeleteGroup extends StatelessWidget {
  const DeleteGroup({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const .symmetric(horizontal: AppNumber.padding),
      child: Row(
        mainAxisAlignment: .spaceBetween,
        children: [
          DeleteButton(
            label: context.tr(AppL10n.deleteChecked),
            onPressed: () {},
          ),
          DeleteButton(
            label: context.tr(AppL10n.deleteEmpty),
            onPressed: () {},
          ),
        ],
      ),
    );
  }
}
