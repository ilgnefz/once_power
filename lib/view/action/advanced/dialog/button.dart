import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_dropdown/flutter_dropdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/model/advance.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/widget/base/dropdown.dart';
import 'package:once_power/widget/base/text.dart';

class ButtonGroup extends ConsumerWidget {
  const ButtonGroup({
    super.key,
    required this.group,
    required this.onComplete,
    required this.onCompleteExit,
    required this.onGroupChange,
    this.showComplete = true,
  });

  final String group;
  final void Function() onComplete;
  final void Function() onCompleteExit;
  final void Function(String) onGroupChange;

  /// 编辑已有菜单时不显示「确认」：留一个「确认并关闭」就够，避免用户在
  /// 编辑态里反复确认又加出重复的一条。
  final bool showComplete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 可选的分组来自文件上的 group 字段（整理模式填的），没有分组时就只有
    // 「全部」一项 —— 之前这里写死 0/1/2，选中的名字根本对不上任何文件。
    final Set<String> groups = <String>{
      for (final FileInfo file in ref.watch(sortListProvider))
        if (file.group.isNotEmpty) file.group,
    };
    final List<String> names = groups.toList()..sort();
    return Container(
      height: AppNumber.widgetHeight,
      padding: .symmetric(horizontal: AppNumber.padding),
      child: Row(
        spacing: AppNumber.spaceSmall,
        children: [
          BaseText('${context.tr(AppL10n.applyGroup)}:'),
          EasyTextDropdown<String>(
            value: group,
            items: <TextDropdownItem<String>>[
              TextDropdownItem<String>(
                advanceAllGroup,
                label: context.tr(AppL10n.all),
              ),
              for (final String name in names)
                TextDropdownItem<String>(name, label: name),
            ],
            onChanged: onGroupChange,
          ),
          const Spacer(),
          if (showComplete)
            TextButton(
              onPressed: onComplete,
              child: Text(context.tr(AppL10n.ok)),
            ),
          TextButton(
            onPressed: onCompleteExit,
            child: Text(context.tr(AppL10n.okExist)),
          ),
        ],
      ),
    );
  }
}
