import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/update/csv.dart';
import 'package:once_power/model/csv.dart';
import 'package:once_power/provider/csv.dart';

import '../add.dart';
import '../pick.dart';
import 'item.dart';
import 'menus.dart';
import 'top.dart';

/// CSV 改名面板：上传映射表后整块替换左侧功能区。
///
/// 上传入口在底部 CSV 按钮，数据进 [cSVDataProvider] 后由 ActionView 切到这里。
/// 表头 A / B 点一下切换「哪列当原名」，单元格失焦即写回并重算文件名。
class CSVView extends ConsumerWidget {
  const CSVView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    const List<String> titles = <String>['A', 'B'];
    final List<CSVRenameInfo> list = ref.watch(cSVDataProvider);

    return SizedBox(
      // 宽度由 ActionView 统一决定（设置里可自定义），这里只撑满。
      width: double.infinity,
      child: Column(
        children: [
          const CSVTop(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppNumber.padding),
            child: Row(
              children: titles.map((String e) {
                return Expanded(
                  child: InkWell(
                    mouseCursor: SystemMouseCursors.click,
                    onTap: () {
                      ref.read(cSVNameColumnProvider.notifier).update(e);
                      cSVUpdateName(ref);
                    },
                    child: Container(
                      height: AppNumber.csvDataHeight,
                      color: theme.colorScheme.primary,
                      alignment: Alignment.center,
                      child: Text(
                        e,
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: list.length,
              itemBuilder: (BuildContext context, int index) => Container(
                key: UniqueKey(),
                margin: const EdgeInsets.symmetric(
                  horizontal: AppNumber.padding,
                ),
                color: index % 2 == 0
                    ? null
                    : theme.colorScheme.primary.withValues(alpha: .04),
                child: Row(
                  children: [
                    CsvDataItem(
                      index: index,
                      flag: 'A',
                      text: list[index].nameA,
                    ),
                    CsvDataItem(
                      index: index,
                      flag: 'B',
                      text: list[index].nameB,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppNumber.spaceSmall),
          const MenuGroup(),
          const AddGroup(),
          const SizedBox(height: AppNumber.spaceSmall),
          const PickerGroup(),
        ],
      ),
    );
  }
}
