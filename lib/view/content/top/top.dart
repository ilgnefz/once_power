import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/thumbnail.dart';
import 'package:once_power/core/update/update.dart';
import 'package:once_power/enmu/app.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/provider/switch.dart';
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/provider/tv.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/view/content/top/filter.dart';
import 'package:once_power/view/content/top/normal.dart';
import 'package:once_power/view/content/top/view.dart';
import 'package:once_power/widget/base/checkbox.dart';
import 'package:once_power/widget/base/icon.dart';

class ContentTop extends StatelessWidget {
  const ContentTop({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppNumber.topHeight,
      padding: .only(right: AppNumber.padding),
      child: Row(
        children: [
          Consumer(
            builder: (_, ref, _) {
              // 全选框只是列表状态的投影，不另存一份 state——存了就会和
              // fileListProvider 打架：checkAll 之后列表一变，build 重算又把
              // 手写的 state 覆盖掉。record 做 key，只有这两项真的变了才重建。
              // 三态：全选 true / 部分 null / 没选 false。
              final (bool isEmpty, bool? checked) = ref.watch(
                fileListProvider.select((List<FileInfo> files) {
                  // 一次遍历同时算出三态：空 / 全选 / 部分 / 没选。
                  // 用 where().length 会多建一个中间列表，几万个文件时每帧都
                  // 在白做这件事。
                  if (files.isEmpty) return (true, false);
                  bool hasChecked = false;
                  bool hasUnchecked = false;
                  for (final FileInfo file in files) {
                    if (file.checked) {
                      hasChecked = true;
                    } else {
                      hasUnchecked = true;
                    }
                    // 两态都出现了就已经能定成「部分」，不必数完。
                    if (hasChecked && hasUnchecked) break;
                  }
                  return (
                    false,
                    !hasChecked
                        ? false
                        : hasUnchecked
                        ? null
                        : true,
                  );
                }),
              );
              return EasyCheckbox(
                checked: checked,
                // 空列表没有可切换的对象，禁用比让它空点一下闪一下要好。
                // 勾着 → 全不选；横杠 / 空 → 全选；忽略 value，Checkbox 的
                // tristate 循环顺序（false→true→null）跟业务语义对不上。
                onChanged: isEmpty
                    ? null
                    : (value) {
                        ref
                            .read(fileListProvider.notifier)
                            .toggleAllChecked(checked != true);
                        // 全选 / 全不选同样是「参不参与重命名」的开关，
                        // 改完得重算，否则没勾选的那些还挂着上一轮的新名。
                        requestUpdateName(ref);
                      },
              );
            },
          ),
          Expanded(
            child: Consumer(
              builder: (_, ref, _) {
                bool isOrganize = ref.watch(
                  currentModeProvider.select((m) => m.isOrganize),
                );
                bool isDateModify = ref.watch(isDateModeProvider);
                bool isViewMode = ref.watch(isViewModeProvider);
                if ((!isOrganize && isViewMode) || isDateModify) {
                  return const ViewTop();
                }
                return NormalTop(isOrganize: isOrganize);
              },
            ),
          ),
          const TopFilter(),
          Consumer(
            builder: (_, ref, _) => ClickIcon(
              onPressed: () {
                cancelThumbnails();
                ref.read(fileListProvider.notifier).clear();
                // 影视视图的改名 / 顺序跟着这批视频一起走。
                ref.read(tvGroupLayoutProvider.notifier).reset();
              },
              icon: Icons.delete,
            ),
          ),
        ],
      ),
    );
  }
}
