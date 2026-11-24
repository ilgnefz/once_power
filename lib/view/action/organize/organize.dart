import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/view/action/organize/date.dart';
import 'package:once_power/view/action/organize/delete.dart';
import 'package:once_power/view/action/organize/group.dart';
import 'package:once_power/view/action/organize/other.dart';
import 'package:once_power/view/action/organize/target.dart';
import 'package:once_power/view/action/organize/tip.dart';
import 'package:once_power/view/action/organize/type.dart';

import '../add.dart';
import '../pick.dart';

class OrganizeView extends StatelessWidget {
  const OrganizeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: .symmetric(vertical: AppNumber.spaceMedium),
      child: Column(
        children: const [
          Expanded(child: TipGroup()),
          TargetInput(),
          SizedBox(height: AppNumber.spaceMedium),
          GroupGroup(),
          SizedBox(height: AppNumber.spaceMedium),
          TypeGroup(),
          SizedBox(height: AppNumber.spaceSmall),
          OtherGroup(),
          SizedBox(height: AppNumber.spaceSmall),
          DateGroup(),
          SizedBox(height: AppNumber.spaceSmall),
          AddGroup(),
          SizedBox(height: AppNumber.spaceSmall),
          DeleteGroup(),
          SizedBox(height: AppNumber.spaceMedium),
          PickerGroup(isOrganize: true),
        ],
      ),
    );
  }
}
