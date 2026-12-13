import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/core/update/update.dart';
import 'package:once_power/core/upload.dart';
import 'package:once_power/enmu/app.dart';
import 'package:once_power/provider/controller.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/provider/scan.dart';
import 'package:once_power/provider/switch.dart';
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/view/content/empty.dart';
import 'package:once_power/widget/content/shortcut.dart';

import 'grid/grid.dart';
import 'list/list.dart';
import 'top/top.dart';
import 'tv/tv.dart';

class ContentView extends StatelessWidget {
  const ContentView({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const RepaintBoundary(child: ContentTop()),
        Expanded(
          // 快捷键挂在内容区这一支上：焦点在这里时 Ctrl+A / Delete / 方向键
          // 才生效，焦点跑到上面的输入框里就让位给输入框。
          child: ContentShortcut(
            // 空白处（空态、列表末尾的留白）右键：只有这一份通用菜单。
            // 行 / 格子里各自有自己的菜单，由 onSecondaryTap 自己弹
            // （内层手势先赢，这里不会再触发）。
            child: Consumer(
              builder: (BuildContext context, WidgetRef ref, Widget? child) {
                // 扫描结束（跑完 / 取消 / 出错）后再统一算一遍新名称：
                // 扫描期间 fileList 是分批追加的，边扫边算等于算 n 遍。
                // 放在视图层是因为重命名要读匹配、修改框和当前模式这些 UI 状态。
                // 必须直接写在 Consumer 的 build 里，套一层 Builder 会失去
                // “正在 build” 的上下文，ref.listen 会断言失败。
                ref.listen<bool>(
                  scanProvider.select((ScanState s) => s.running),
                  (bool? previous, bool running) {
                    if (previous != true || running) return;
                    // 重算新名字要遍历整张表（几万条），而这一帧还得把通知卡
                    // 从「读取中」改成「完成」、列表里可能刚追加了一大批。
                    // 挤在同一帧，卡片看着就像卡了一下；等这一帧画完再算。
                    final ProviderContainer container =
                        ProviderScope.containerOf(ref.context, listen: false);
                    WidgetsBinding.instance.addPostFrameCallback(
                      (_) => updateNameBy(container),
                    );
                  },
                );
                // 只关心「有没有在扫」，否则 100ms 一次的计时刷新
                // 会把整个内容区跟着重建。
                final bool scanning = ref.watch(
                  scanProvider.select((ScanState s) => s.running),
                );
                final List<FileInfo> files = ref.watch(fileListProvider);
                final bool isOrganize = ref.watch(
                  currentModeProvider.select((mode) => mode.isOrganize),
                );
                // 整理模式强制列表：网格没有文件夹列，看不到目标预览。
                final bool isGrid =
                    !isOrganize && ref.watch(isViewModeProvider);
                // 影视模式有自己的内容区，和列表 / 网格不是一套。
                final bool isTV = ref.watch(isTVModeProvider);

                late final Widget body;
                if (files.isEmpty) {
                  // 读取期间列表是空的，用空态的位置报一句「正在读取」；
                  // 进度和取消都在通知卡上。
                  body = EmptyView(scanning: scanning);
                } else if (isTV) {
                  body = const TVContent();
                } else if (isGrid) {
                  body = ContentGridView();
                } else {
                  body = ContentListView();
                }

                return GestureDetector(
                  // 点在列表末尾的留白 / 空态上：取消选中。条目自己的点击（行、
                  // 格子里的手势）会先赢下手势竞技场，这里只在没点中条目时收到。
                  behavior: HitTestBehavior.opaque,
                  onTap: ref.read(selectionControllerProvider).clear,
                  child: DropTarget(
                    onDrop: (DropDetails details) => dropFiles(details, ref),
                    child: body,
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
