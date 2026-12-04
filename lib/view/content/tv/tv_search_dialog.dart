import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/model/tv.dart';
import 'package:once_power/widget/action/input.dart';
import 'package:once_power/widget/base/dialog.dart';
import 'package:once_power/widget/base/frosted_dialog.dart';
import 'package:once_power/widget/base/text.dart';

/// 点分组行尾的搜索图标：自己填个片名重查一次。
///
/// 用来兜住「自动解析出来的名字查不到 / 查错了」的情况：候选列表里挑不到
/// 想要的，就把组名换成别的写法再搜一遍。输入的词只影响查询，**不改分组名**
/// ——组名是用户自己命名的东西，搜一次就跟着变会很意外。
Future<void> showTvSearchDialog(
  BuildContext context,
  TVGroup group,
  void Function(String title) onSearch,
) => showFrostedCompactDialog<void>(
  context: context,
  builder: (BuildContext dialogContext) => _TvSearchDialog(
    title: dialogContext.tr(AppL10n.tvSearchTitle),
    initial: group.title,
    onSearch: onSearch,
  ),
);

class _TvSearchDialog extends StatefulWidget {
  const _TvSearchDialog({
    required this.title,
    required this.initial,
    required this.onSearch,
  });

  final String title;

  /// 初值用当前组名：多数时候用户只是想改掉其中一个词，不用从空白开始敲。
  final String initial;
  final void Function(String title) onSearch;

  @override
  State<_TvSearchDialog> createState() => _TvSearchDialogState();
}

class _TvSearchDialogState extends State<_TvSearchDialog> {
  late final TextEditingController controller = TextEditingController(
    text: widget.initial,
  );
  String? _error;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void _search() {
    final String query = controller.text.trim();
    if (query.isEmpty) {
      setState(() => _error = context.tr(AppL10n.tvSearchRequired));
      return;
    }
    widget.onSearch(query);
    // 校验没过时弹窗得留着，所以走 `autoPop: false` 自己关。
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return EasyDialog(
      title: widget.title,
      padding: const EdgeInsets.symmetric(horizontal: AppNumber.padding),
      autoPop: false,
      saveLabel: context.tr(AppL10n.tvSearchConfirm),
      onSave: _search,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          EasyInput(
            hintText: context.tr(AppL10n.tvSearchHint),
            value: controller.text,
            onChanged: (value) {
              controller.text = value;
              if (_error != null) setState(() => _error = null);
            },
          ),
          const SizedBox(height: AppNumber.spaceSmall),
          BaseText(
            context.tr(AppL10n.tvSearchNote),
            maxLines: null,
            fontSize: 12,
            color: Theme.of(context).hintColor,
          ),
          if (_error != null) ...[
            const SizedBox(height: AppNumber.spaceSmall),
            BaseText(
              _error!,
              maxLines: null,
              fontSize: 12,
              color: Theme.of(context).colorScheme.error,
            ),
          ],
        ],
      ),
    );
  }
}
