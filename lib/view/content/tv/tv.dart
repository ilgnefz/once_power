import 'package:flutter_drag_expansion/flutter_drag_expansion.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/context_menu.dart';
import 'package:once_power/core/tv_reorder.dart';
import 'package:once_power/model/tv.dart';
import 'package:once_power/provider/controller.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/provider/tv.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/view/content/empty.dart';
import 'package:once_power/view/content/tv/tv_folder.dart';
import 'package:once_power/view/content/tv/tv_item.dart';
import 'package:once_power/view/content/tv/tv_rename_dialog.dart';

/// 分组标题行的高度，也是拖分组时的行高。
///
/// 和 `AppNumber.widgetHeight` 对齐：`TvFolderHeader` 不再自己写死高度，撑满
/// 这个值，标题条上下就不会多出一条缝。
const double _groupHeaderHeight = AppNumber.widgetHeight;

/// 影视模式的内容区：视频按「剧集 / 番剧 / 电影 / 其他」分组摆开。
///
/// 分组和条目都由**同一个** `DragExpansionList` 管：分组能换顺序，条目能
/// 在组内换位置、也能拖进别的分组。跨组拖动是这个组件的核心能力，别为了绕开
/// 某一处 bug 把分组拆成一个个独立列表 —— 那样跨组拖动和跨组多选就都没了。
///
/// 这里只做装配：分组是解析出来的（见 `buildTVGroups`）；条目内容、标题行、
/// 改名弹窗、拖动结果落地各自在相邻的文件里（`tv_item.dart` /
/// `tv_folder.dart` / `tv_rename_dialog.dart` / `core/tv_reorder.dart`）。
class TVContent extends ConsumerWidget {
  const TVContent({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<TVGroup> groups = ref.watch(tvGroupsProvider);
    if (groups.isEmpty) return const EmptyView();
    final ScrollController controller = ref.watch(contentScrollProvider).tv;
    // 底部那个「列表 / 网格」开关同时管影视视图：条目样式原样复用，只换排布。
    final bool isGrid = ref.watch(isViewModeProvider);
    // 右键菜单要「文件在列表里的下标」：一次算好，别在每个条目里 indexOf。
    final List<FileInfo> files = ref.watch(sortListProvider);
    final Map<String, int> indexById = <String, int>{
      for (int i = 0; i < files.length; i++) files[i].id: i,
    };
    return Scrollbar(
      controller: controller,
      // 组件自己就是滚动列表（行级虚拟化），不要再套 SingleChildScrollView：
      // 那样高度无界会退化成一次性构建的 Column，上千条视频会卡。
      child: DragExpansionList(
        controller: controller,
        padding: const EdgeInsets.only(
          right: AppNumber.padding,
          bottom: AppNumber.padding,
        ),
        folders: <DragExpansionFolder>[
          for (final TVGroup group in groups)
            _folder(ref, group, isGrid, indexById, files),
        ],
        style: _style(context, isGrid),
        // 分组换顺序、组内换位置、跨组搬文件，全从这一个回调出去。
        onChanged: (List<DragExpansionFolder> next) => reorderTv(ref, next),
      ),
    );
  }

  /// 条目样式：列表 / 网格只差排布，其余照旧。
  DragExpansionStyle _style(BuildContext context, bool isGrid) {
    return DragExpansionStyle(
      radius: AppNumber.radius,
      folderHeight: _groupHeaderHeight,
      fileHeight: AppNumber.topHeight,
      viewMode: isGrid
          ? DragExpansionViewMode.grid
          : DragExpansionViewMode.list,
      gridMaxCellWidth: AppNumber.gridCellWidth,
      gridMainAxisExtent: AppNumber.gridCellWidth * 6 / 5,
      gridMainAxisSpacing: AppNumber.spaceSmall,
      gridCrossAxisSpacing: AppNumber.spaceSmall,
      // 组与组之间不留缝：标题行自己就是一块带底色的圆角条，再加间隔会像
      // 断开的两个列表。
      folderSpacing: 0,
      // 默认文件占位是全透明的，拖起来像「没让位」；给一块空白底：不叠
      // 主题色，就是条目让开后露出来的那一片（亮色纯白、暗色取 surface），
      // 既看得出「这里空了一格」，又不会被误认成选中态。
      placeholderBuilder: (BuildContext context) {
        final ThemeData theme = Theme.of(context);
        return Container(
          decoration: BoxDecoration(
            color: theme.brightness == Brightness.light
                ? Colors.white
                : theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(AppNumber.radius),
          ),
        );
      },
      // 条目自带左右内边距，缩进交给它自己，组件别再往里挤。
      indent: 0,
      // 标题条要满宽（一条底色块），左右留白由 `TvFolderHeader` 自己管：
      // 这里的 padding 只会把整块头往里推，条内的图标 / 文字看不出变化。
      folderPadding: .zero,
    );
  }

  /// 把分组和它自己的条目摆在一起：id 是身份，内容由 builder 现场拼。
  ///
  /// 这样不用在列表级 builder 里再按 id 查 FileInfo / 图标——`episode` 和
  /// `group` 本来就在手边，直接捕获进闭包。
  DragExpansionFolder _folder(
    WidgetRef ref,
    TVGroup group,
    bool isGrid,
    Map<String, int> indexById,
    List<FileInfo> files,
  ) {
    return DragExpansionFolder(
      id: group.id,
      // 一进来就摊开：用户是来核对「分对了没有」的，全折起来等于没分。
      initiallyExpanded: true,
      builder: (BuildContext context) => TvFolderHeader(
        group: group,
        onRename: () => showTvRenameDialog(
          context,
          group,
          (String name) =>
              ref.read(tvGroupLayoutProvider.notifier).rename(group.id, name),
        ),
      ),
      files: <DragExpansionFile>[
        for (final TVEpisode episode in group.episodes)
          DragExpansionFile(
            id: episode.file.id,
            builder:
                (BuildContext context, DragExpansionFileSelection selection) {
                  final int? index = indexById[episode.file.id];
                  return TvItem(
                    file: episode.file,
                    selection: selection,
                    isGrid: isGrid,
                    onSecondaryTap: index == null
                        ? (Offset _) {}
                        : (Offset position) => showRightContextMenu(
                            context,
                            ref,
                            position,
                            index,
                            files,
                          ),
                  );
                },
          ),
      ],
    );
  }
}
