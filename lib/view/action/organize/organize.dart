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

/// 整理页自上而下：说明、目标、五种整理方式、两个删除、底部应用。
///
/// 说明吃掉剩余高度（[Expanded]），所以窗口高的时候多出来的空间在顶部，
/// 底部这一串控件不会跟着浮在半空 —— 和旧版一致。
const SizedBox _space = SizedBox(height: AppNumber.spaceMedium);

class OrganizeView extends StatelessWidget {
  const OrganizeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const .symmetric(vertical: AppNumber.spaceMedium),
      child: Column(
        children: const <Widget>[
          Expanded(child: TipGroup()),
          _space,
          TargetInput(),
          _space,
          GroupGroup(),
          _space,
          TypeGroup(),
          _space,
          OtherGroup(),
          SizedBox(height: AppNumber.spaceSmall),
          // 日期三个下拉和「添加」贴在一起：它们都是「日期分类」的细项，
          // 拉开距离会让人以为是两组设置。
          DateGroup(),
          SizedBox(height: AppNumber.spaceSmall),
          AddGroup(),
          SizedBox(height: AppNumber.spaceSmall),
          DeleteGroup(),
          _space,
          PickerGroup(isOrganize: true),
          _space,
        ],
      ),
    );
  }
}
