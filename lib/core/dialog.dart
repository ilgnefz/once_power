import 'package:material_ui/material_ui.dart';
import 'package:once_power/model/actions.dart';
import 'package:once_power/model/advance.dart';
import 'package:once_power/view/action/advanced/dialog/dialog.dart';
import 'package:once_power/view/action/organize/group_dialog.dart';
import 'package:once_power/view/action/organize/type_dialog.dart';
import 'package:once_power/view/content/grid/preview/preview.dart';
import 'package:once_power/view/setting/setting.dart';

void showAdvanceView(BuildContext context, PresetAction action) {
  showDialog(
    context: context,
    builder: (BuildContext _) => AdvanceActionDialog(action),
  );
}

/// 编辑一条已有菜单：按它的类型打开对应弹窗，确认后原地更新。
void showAdvanceEditView(BuildContext context, AdvanceMenuModel menu) {
  showDialog(
    context: context,
    builder: (BuildContext _) => AdvanceActionDialog(switch (menu) {
      AdvanceMenuDelete() => PresetAction.delete,
      AdvanceMenuAdd() => PresetAction.add,
      AdvanceMenuReplace() => PresetAction.replace,
    }, menu: menu),
  );
}

void showOrganizeGroupView(BuildContext context) {
  showDialog(
    context: context,
    builder: (BuildContext _) => OrganizeGroupDialog(),
  );
}

void showOrganizeTypeView(BuildContext context) {
  showDialog(
    context: context,
    builder: (BuildContext _) => OrganizeTypeDialog(),
  );
}

void showPreviewView(BuildContext context, int index) {
  // showDialog(
  //   context: context,
  //   builder: (BuildContext _) => Dialog(
  //     insetPadding: .zero,
  //     backgroundColor: Colors.transparent,
  //     child: PreviewView(index: index),
  //   ),
  // );
  Navigator.of(context).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 200),
      reverseTransitionDuration: const Duration(milliseconds: 150),
      pageBuilder: (context, animation, secondaryAnimation) =>
          PreviewView(index: index),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        );
      },
    ),
  );
}

void showSettingView(BuildContext context) {
  showDialog(
    context: context,
    builder: (BuildContext _) => const SettingView(),
  );
}
