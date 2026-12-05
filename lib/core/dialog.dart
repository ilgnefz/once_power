import 'package:material_ui/material_ui.dart';
import 'package:once_power/enmu/app.dart';
import 'package:once_power/enmu/preset.dart';
import 'package:once_power/model/advance.dart';
import 'package:once_power/model/rule.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/view/action/advanced/dialog/dialog.dart';
import 'package:once_power/view/action/advanced/preset/add.dart';
import 'package:once_power/view/action/advanced/preset/export.dart';
import 'package:once_power/view/action/advanced/preset/import.dart';
import 'package:once_power/view/action/organize/group_dialog.dart';
import 'package:once_power/view/action/organize/type_dialog.dart';
import 'package:once_power/view/content/grid/preview/preview.dart';
import 'package:once_power/view/content/group/auto.dart';
import 'package:once_power/view/content/group/edit.dart';
import 'package:once_power/view/content/group/rule.dart';
import 'package:once_power/view/content/top/filter_detail.dart';
import 'package:once_power/view/bottom/export_file.dart';
import 'package:once_power/view/content/top/rule_filter.dart';
import 'package:once_power/view/setting/log_preview.dart';
import 'package:once_power/view/setting/setting.dart';
import 'package:once_power/widget/base/frosted_dialog.dart';

import 'log.dart';

void showAdvanceView(BuildContext context, PresetAction action) {
  showFrostedDialog(
    context: context,
    builder: (BuildContext _) => AdvanceActionDialog(action),
  );
}

/// 编辑一条已有菜单：按它的类型打开对应弹窗，确认后原地更新。
void showAdvanceEditView(BuildContext context, AdvanceMenuModel menu) {
  showFrostedDialog(
    context: context,
    builder: (BuildContext _) => AdvanceActionDialog(switch (menu) {
      AdvanceMenuDelete() => PresetAction.delete,
      AdvanceMenuAdd() => PresetAction.add,
      AdvanceMenuReplace() => PresetAction.replace,
    }, menu: menu),
  );
}

/// 保存当前指令为预设；传 [preset] 则是重命名它。
void showPresetSaveView(BuildContext context, [AdvancePreset? preset]) {
  showFrostedDialog(
    context: context,
    builder: (BuildContext _) => SavePresetView(preset: preset),
  );
}

void showPresetImportView(BuildContext context) {
  showFrostedDialog(
    context: context,
    builder: (BuildContext _) => const PresetImportView(),
  );
}

void showPresetExportView(BuildContext context) {
  showFrostedDialog(
    context: context,
    builder: (BuildContext _) => const PresetExportView(),
  );
}

void showOrganizeGroupView(BuildContext context) {
  showFrostedDialog(
    context: context,
    builder: (BuildContext _) => OrganizeGroupDialog(),
  );
}

void showOrganizeTypeView(BuildContext context) {
  showFrostedDialog(
    context: context,
    builder: (BuildContext _) => OrganizeTypeDialog(),
  );
}

/// 编辑组：给 [ids] 这批条目选 / 新建一个组。
void showGroupEditView(BuildContext context, [List<String>? ids]) {
  showFrostedDialog(
    context: context,
    builder: (BuildContext _) => EditGroupDialog(ids: ids),
  );
}

/// 条件分组：按字段条件给已勾选的文件设组。
void showRuleGroupView(BuildContext context, FileInfo file) {
  showFrostedDialog(
    context: context,
    builder: (BuildContext _) => RuleGroupDialog(file: file),
  );
}

/// 自动分组（按日期）：弹窗把选项带回来，调用方再动手分组。
Future<DateGroupInfo?> showAutoGroupView(BuildContext context) =>
    showFrostedDialog<DateGroupInfo>(
      context: context,
      builder: (BuildContext _) => const AutoGroupDialog(),
    );

void showPreviewView(BuildContext context, String path) {
  Navigator.of(context).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 200),
      reverseTransitionDuration: const Duration(milliseconds: 150),
      pageBuilder: (context, animation, secondaryAnimation) =>
          PreviewView(path: path),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        );
      },
    ),
  );
}

/// 按扩展名 / 按文件夹筛选的面板。
void showFilterDetailView(BuildContext context, {bool isFolder = false}) {
  showFrostedDialog(
    context: context,
    builder: (BuildContext _) => FilterDetailDialog(isFolder: isFolder),
  );
}

/// 条件过滤：按字段规则移除 / 勾选 / 取消勾选。
void showFilterRuleView(BuildContext context) {
  showFrostedDialog(
    context: context,
    builder: (BuildContext _) => const FilterRuleDialog(),
  );
}

/// 设置弹窗。[tab] 指定打开时落在哪一页，不传就是第一页。
///
/// 本文件里的弹窗统一走 [showFrostedDialog]（磨砂背景 + 缩放上浮），小确认框
/// 用 [showFrostedCompactDialog] 的轻参数。
void showSettingView(BuildContext context, {SettingType? tab}) {
  showFrostedDialog(
    context: context,
    builder: (BuildContext _) => SettingView(tab: tab),
  );
}

/// 导出文件名：文件名输入 + CSV/TXT + 带扩展名。
void showExportMenu(BuildContext context) {
  showFrostedDialog(
    context: context,
    builder: (BuildContext _) => const ExportFileView(),
  );
}

void showLogPreview(
  BuildContext context,
  List<RenameLog> logs,
  RenameLog selected, {
  required void Function(RenameLog log) onRestore,
}) {
  showFrostedDialog<void>(
    context: context,
    builder: (_) =>
        LogPreviewDialog(logs: logs, initial: selected, onRestore: onRestore),
  );
}
