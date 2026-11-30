import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/filter.dart';
import 'package:once_power/core/group.dart' show typeName;
import 'package:once_power/core/notification.dart' show showInfoNotification;
import 'package:once_power/provider/file.dart';
import 'package:once_power/provider/list.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/widget/base/button.dart';
import 'package:once_power/widget/base/checkbox.dart';
import 'package:once_power/widget/base/dialog.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:once_power/widget/base/text.dart';

/// 按扩展名 / 按文件夹筛选。
///
/// 两个面板长得一样，只差中间那块列表：扩展名按类型分组、文件夹一行一个
/// 完整路径。勾选即时生效 —— 没有「确定」这一步，底下一排按钮是批量的快捷
/// 操作（只留勾选的 / 移除勾选的 / 反选 / 全选），关掉窗口不会撤销任何东西。
///
/// 用 [BaseDialog] 而不是 [EasyDialog]：底部要放五个平级按钮，不是「取消 /
/// 保存」那种二选一。
class FilterDetailDialog extends ConsumerWidget {
  const FilterDetailDialog({super.key, this.isFolder = false});

  final bool isFolder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BaseDialog(
      width: AppNumber.dialog,
      child: Padding(
        padding: const .symmetric(vertical: AppNumber.padding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: AppNumber.widgetHeight,
              child: BaseText(
                context.tr(
                  isFolder ? AppL10n.filterFolder : AppL10n.filterExtension,
                ),
                fontSize: 16,
              ),
            ),
            const SizedBox(height: AppNumber.spaceMedium),
            // Flexible + 滚动：条目多了只滚中间这块，标题和按钮钉住。
            Flexible(
              child: Padding(
                padding: const .symmetric(horizontal: AppNumber.padding),
                child: SingleChildScrollView(
                  child: isFolder
                      ? const _FolderList()
                      : const _ExtensionList(),
                ),
              ),
            ),
            const SizedBox(height: AppNumber.space),
            Padding(
              padding: const .symmetric(horizontal: AppNumber.padding),
              // 五个按钮固定排一行、整体居中。窗口窄的时候整体等比缩小，
              // 不折成两行 —— 折行后底部高度会跳，点第二个按钮的位置也跟着跑。
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: AppNumber.spaceMedium,
                children: [
                  _Action(
                    label: context.tr(AppL10n.removeUnchecked),
                    onPressed: () => removeUnchecked(ref),
                  ),
                  _Action(
                    label: context.tr(AppL10n.removeChecked),
                    onPressed: () => removeChecked(ref),
                  ),
                  _Action(
                    label: context.tr(AppL10n.invertSelection),
                    onPressed: () => invertChecked(ref),
                  ),
                  _Action(
                    label: context.tr(AppL10n.filterAll),
                    onPressed: () => toggleAll(ref),
                  ),
                  _Action(
                    label: context.tr(AppL10n.filterClose),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 底部那排按钮的一个：等分剩余宽度、居中，放不下就整体缩小。
///
/// `Flexible` 必须直接挂在 `Row` 下 —— 本组件只是 `StatelessWidget`，
/// 中间没有 RenderObject，所以父级关系依然成立。
class _Action extends StatelessWidget {
  const _Action({required this.label, required this.onPressed});

  final String label;
  final void Function() onPressed;

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: EasyButton(label: label, onPressed: onPressed),
      ),
    );
  }
}

/// 按某个键分组后，各组是不是「全都勾着」。
///
/// 一次遍历算完所有组，而不是每组自己扫一遍列表：类型多、文件夹多的时候
/// 后者是 N 次全表扫描，点一下复选框要几十毫秒。
Map<String, bool> _checkedBy(
  Iterable<FileInfo> files,
  String Function(FileInfo file) key,
) {
  final Map<String, bool> checked = <String, bool>{};
  for (final FileInfo file in files) {
    final String name = key(file);
    checked[name] = (checked[name] ?? true) && file.checked;
  }
  return checked;
}

/// 扩展名：按类型分块，块内一行铺开。
class _ExtensionList extends ConsumerWidget {
  const _ExtensionList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Map<FileType, List<String>> groups = ref.watch(
      extensionGroupsProvider,
    );
    final Map<String, bool> checked = _checkedBy(
      ref.watch(fileListProvider),
      (FileInfo file) => file.ext,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppNumber.spaceMedium,
      children: [
        for (final MapEntry<FileType, List<String>> entry
            in groups.entries) ...[
          _GroupHeader(label: typeName(entry.key)),
          Wrap(
            spacing: AppNumber.space,
            runSpacing: AppNumber.spaceMedium,
            // 扩展名长短不一，左对齐会参差；每行居中看着更整齐。
            alignment: WrapAlignment.center,
            children: [
              for (final String ext in entry.value)
                _ExtensionCheck(ext: ext, checked: checked[ext] ?? false),
            ],
          ),
        ],
      ],
    );
  }
}

class _ExtensionCheck extends ConsumerWidget {
  const _ExtensionCheck({required this.ext, required this.checked});

  final String ext;
  final bool checked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return EasyCheckbox(
      checked: checked,
      label: ext,
      onChanged: (_) => toggleExtension(ref, ext),
    );
  }
}

/// 文件夹：一行一个，点整行切换勾选，右侧复制路径。
class _FolderList extends ConsumerWidget {
  const _FolderList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<String> folders = ref.watch(folderListProvider);
    final Map<String, bool> checked = _checkedBy(
      ref.watch(fileListProvider),
      (FileInfo file) => file.folder,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppNumber.spaceSmall,
      children: [
        for (final String folder in folders)
          _FolderRow(folder: folder, checked: checked[folder] ?? false),
      ],
    );
  }
}

class _FolderRow extends ConsumerWidget {
  const _FolderRow({required this.folder, required this.checked});

  final String folder;
  final bool checked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return InkWell(
      mouseCursor: SystemMouseCursors.click,
      onTap: () => toggleFolder(ref, folder),
      borderRadius: .circular(AppNumber.radiusSmall),
      child: Row(
        spacing: AppNumber.spaceSmall,
        children: [
          // 复选框只显示：手势统一交给整行，不然一次点击会被两处各算一次。
          IgnorePointer(
            child: EasyCheckbox(checked: checked, onChanged: (_) {}),
          ),
          Expanded(
            child: BaseText(
              folder,
              // 路径比弹窗宽是常态，截断而不是换行，列表才稳。
              overflow: TextOverflow.ellipsis,
            ),
          ),
          ClickIcon(
            tip: context.tr(AppL10n.filterCopy),
            icon: Icons.content_copy_rounded,
            iconSize: 14,
            size: 24,
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: folder));
              // 复制本身不会失败，但 await 之后要确认还挂在树上再发通知。
              if (!context.mounted) return;
              showInfoNotification(context.tr(AppL10n.filterCopy), folder);
            },
          ),
        ],
      ),
    );
  }
}

/// 分块标题：两侧细线夹一段类型名。
class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: AppNumber.spaceMedium,
      children: [
        const Expanded(child: Divider(height: 1)),
        BaseText(
          label,
          fontSize: 12,
          color: Theme.of(context).colorScheme.primary,
        ),
        const Expanded(child: Divider(height: 1)),
      ],
    );
  }
}
