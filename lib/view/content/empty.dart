import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/constant/icon.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/enmu/app.dart';
import 'package:once_power/provider/switch.dart';
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:once_power/widget/base/text.dart';

class EmptyView extends ConsumerWidget {
  const EmptyView({super.key, this.scanning = false});

  /// 正在读取：还没有条目落进列表的那一小段。这时不该喊「把文件拖进来」，
  /// 要说明的是机器正在忙。
  final bool scanning;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Color color = Theme.of(context).colorScheme.primary;
    bool isOrganize = ref.watch(currentModeProvider).isOrganize;
    // 影视模式只收视频，提示语和图标都得跟着换：这时候喊「拖动文件（夹）」
    // 是在骗人 —— 拖进来的图片会被立刻过滤掉。
    final bool isTV = ref.watch(isTVModeProvider);
    bool viewInfo = !isOrganize && !isTV && ref.watch(isViewModeProvider);
    final _EmptyKind kind = isTV
        ? _EmptyKind.tv
        : viewInfo
        ? _EmptyKind.grid
        : _EmptyKind.list;
    String label = scanning
        ? context.tr(AppL10n.loading)
        : context.tr(switch (kind) {
            _EmptyKind.tv => AppL10n.empty3,
            _EmptyKind.grid => AppL10n.empty2,
            _EmptyKind.list => AppL10n.empty1,
          });
    return Center(
      child: Column(
        spacing: AppNumber.spaceMedium,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedSwitcher(
            duration: Duration(milliseconds: 200),
            transitionBuilder: (child, animation) =>
                RotationTransition(turns: animation, child: child),
            // key 用空态本身：三种空态互相切换才有转场。
            child: Center(
              key: ValueKey(kind),
              child: switch (kind) {
                _EmptyKind.tv => BaseIcon(
                  svg: AppIcons.video,
                  size: 88,
                  color: color,
                ),
                _EmptyKind.grid => BaseIcon(
                  icon: CupertinoIcons.photo_fill,
                  size: 88,
                  color: color,
                ),
                _EmptyKind.list => BaseIcon(
                  icon: Icons.drive_folder_upload_rounded,
                  size: 88,
                  color: color,
                ),
              },
            ),
          ),
          AnimatedSwitcher(
            duration: Duration(milliseconds: 200),
            transitionBuilder: (child, animation) =>
                ScaleTransition(scale: animation, child: child),
            child: BaseText(
              key: ValueKey(kind),
              label,
              fontSize: 18,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// 空态的三种形态：普通列表 / 网格视图 / 影视模式。
///
/// 文案、图标、`AnimatedSwitcher` 的 key 都按它选。用一个枚举而不是几个
/// bool 拼，是因为「影视 + 网格同时开着」也有确定答案（影视优先），
/// 三处判断必须来自同一个值，否则文案和图标会各说各的。
enum _EmptyKind { list, grid, tv }
