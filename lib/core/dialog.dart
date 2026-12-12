import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/core/address.dart';
import 'package:once_power/core/tv/tv_mix.dart';
import 'package:once_power/enmu/app.dart';
import 'package:once_power/enmu/preset.dart';
import 'package:once_power/enmu/tv.dart';
import 'package:once_power/model/advance.dart';
import 'package:once_power/model/rule.dart';
import 'package:once_power/model/tv.dart';
import 'package:once_power/model/upload.dart';
import 'package:once_power/service/update.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/view/action/advanced/dialog/dialog.dart';
import 'package:once_power/view/action/advanced/preset/add.dart';
import 'package:once_power/view/action/advanced/preset/export.dart';
import 'package:once_power/view/action/advanced/preset/import.dart';
import 'package:once_power/view/action/normal/upload_text.dart';
import 'package:once_power/view/action/organize/group_dialog.dart';
import 'package:once_power/view/action/organize/type_dialog.dart';
import 'package:once_power/view/content/grid/preview/preview.dart';
import 'package:once_power/view/content/group/auto.dart';
import 'package:once_power/view/content/group/edit.dart';
import 'package:once_power/view/content/group/rule.dart';
import 'package:once_power/view/content/top/adjust.dart';
import 'package:once_power/view/content/top/filter_detail.dart';
import 'package:once_power/view/content/tv/tv_rename_dialog.dart';
import 'package:once_power/view/content/tv/tv_search_dialog.dart';
import 'package:once_power/view/content/tv/tv_split_dialog.dart';
import 'package:once_power/view/bottom/export_file.dart';
import 'package:once_power/view/content/top/rule_filter.dart';
import 'package:once_power/view/setting/log/preview.dart';
import 'package:once_power/view/setting/map/key_tip.dart';
import 'package:once_power/view/setting/other/update_dialog.dart';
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

/// 点前缀 / 后缀输入框左侧的文件名胶囊：查看 / 编辑上传的 txt 内容。
///
/// 改完的重算由调用方写回 provider 后自动触发（`renameParamsProvider` 在监听
/// 上传内容），这里只负责把新文本交回去。
void showUploadTextView(
  BuildContext context,
  UploadMarkInfo info, {
  required void Function(String content) onSave,
}) {
  showFrostedCompactDialog<void>(
    context: context,
    builder: (BuildContext _) => UploadTextDialog(info: info, onSave: onSave),
  );
}

/// 影视模式：改分组显示名，也能改类型。
void showTvRenameDialog(
  BuildContext context,
  TVGroup group,
  void Function(String name, TVKind kind) onSave,
) {
  showFrostedCompactDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) => TvNameDialog(
      title: dialogContext.tr(AppL10n.tvRename),
      initial: tvNameRuleOf(group),
      initialKind: group.kind,
      // 改名允许留空：那等于恢复解析出来的原名。
      requireName: false,
      onSave: onSave,
    ),
  );
}

/// 影视模式：新建分组。
void showTvAddDialog(
  BuildContext context,
  void Function(String name, TVKind kind) onCreate,
) {
  showFrostedCompactDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) => TvNameDialog(
      title: dialogContext.tr(AppL10n.tvAddGroup),
      initial: '',
      initialKind: TVKind.other,
      requireName: true,
      onSave: onCreate,
    ),
  );
}

/// 影视模式：自己填个片名重查一次。
void showTvSearchDialog(
  BuildContext context,
  TVGroup group,
  void Function(String title) onSearch,
) {
  showFrostedCompactDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) => TvSearchDialog(
      title: dialogContext.tr(AppL10n.tvSearchTitle),
      initial: group.title,
      onSearch: onSearch,
    ),
  );
}

/// 影视模式：疑似多季的拆分确认。
void showTvSplitDialog(
  BuildContext context,
  TVMixHint hint,
  void Function(String title, int perSeason, TVKind kind) onConfirm,
) {
  showFrostedCompactDialog<void>(
    context: context,
    builder: (_) => TvSplitDialog(hint: hint, onConfirm: onConfirm),
  );
}

/// 视图顶部「图片大小」长按打开的自定义宽度输入框。
void showImageSizeView(
  BuildContext context, {
  required int initial,
  required void Function(int value) onSave,
}) {
  showFrostedDialog<void>(
    context: context,
    builder: (_) => ImageSizeDialog(initial: initial, onSave: onSave),
  );
}

/// 检查更新的结果：有新版本时列出版本号和更新说明，并提供下载入口。
void showUpdateDialog(
  BuildContext context,
  UpdateResult result, {
  required String downloadUrl,
}) {
  showFrostedCompactDialog<void>(
    context: context,
    builder: (_) => UpdateDialog(result: result, downloadUrl: downloadUrl),
  );
}

/// 缺 Key 时的统一提醒：告诉用户去哪填，给「稍后 / 去设置」两个选择。
/// 返回 true 表示用户点了「去设置」；弹窗按钮的文案地图和影视共用。
Future<bool> showKeyMissingTip(
  BuildContext context, {
  required String title,
  required String body,
}) async {
  final bool? go = await showFrostedCompactDialog<bool>(
    context: context,
    builder: (BuildContext _) => KeyMissingTipDialog(title: title, body: body),
  );
  return go == true && context.mounted;
}

/// 本次运行里「勾了重命名里的『位置』但还没填地图 Key」是否已经提醒过。
bool _shownMapKeyTip = false;

/// 勾了「位置」但还没填地图 Key 时提醒一次，点「去设置」跳到 Key 页。
///
/// 只在勾选这个动作时提醒：没 Key 不算出错（名字里照样写经纬度），而悬停
/// 看详情是高频动作，每次都弹窗会很烦，所以那里始终静默。
Future<void> showMapKeyTip(BuildContext context) async {
  if (_shownMapKeyTip || hasMapKey()) return;
  _shownMapKeyTip = true;
  final bool go = await showKeyMissingTip(
    context,
    title: context.tr(AppL10n.mapTipTitle),
    body: context.tr(AppL10n.mapTipBody),
  );
  if (!go || !context.mounted) return;
  showSettingView(context, tab: SettingType.key);
}
