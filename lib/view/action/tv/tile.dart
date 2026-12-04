import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/model/tv.dart';
import 'package:once_power/model/tv_info.dart';
import 'package:once_power/provider/tv_info.dart';
import 'package:once_power/view/content/tv/tv_search_dialog.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:once_power/widget/base/text.dart';

import 'item.dart';

/// 侧边栏的一个分组：收起是一行「组名 + 当前选中」，展开是查到的候选。
///
/// 展开后是这个组查到的候选（点「获取」才有），默认选中第一条 —— 来源的
/// 相关度排序已经把最可能的放在前面，多数时候用户不用改。查不到或者查错了
/// 就点行尾那枚搜索图标，自己填个片名重搜。
class TVGroupTile extends ConsumerStatefulWidget {
  const TVGroupTile({super.key, required this.group, required this.state});

  final TVGroup group;
  final TVInfoState state;

  @override
  ConsumerState<TVGroupTile> createState() => _TVGroupTileState();
}

class _TVGroupTileState extends ConsumerState<TVGroupTile> {
  /// 展开状态：ExpansionTile 自己记着，但行尾的箭头是我们画的，得同步一份
  /// 才知道该朝上还是朝下。初值跟 `initiallyExpanded` 一致。
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.state.fetched;
  }

  @override
  Widget build(BuildContext context) {
    final TVGroup group = widget.group;
    final TVInfoState state = widget.state;
    final TVInfo? current = state.current;
    final ThemeData theme = Theme.of(context);
    // 圆角只在悬停 / 点按的高亮上看得到：这一行本身没有底色，直接画圆角
    // 背景会把侧边栏变成一列卡片。shape 同时也给 ListTile 的 InkWell 当
    // customBorder，水波纹跟着变圆。
    final ShapeBorder shape = RoundedRectangleBorder(
      borderRadius: .circular(AppNumber.radius),
    );
    // 展开态默认会换色：ExpansionTile 内部 defaults 里 iconColor 是主题主色、
    // collapsedIconColor 是 unselectedWidgetColor，header 的 textColor 同理，
    // 中间还有一段 ColorTween。裸 Icon 会跟着从灰变蓝，箭头一转像被选中了，
    // 很扎眼。标题靠 BaseText 自带的颜色躲过去了，箭头没有，所以这里把
    // 两端钉成同一个颜色。
    final Color iconColor =
        theme.iconTheme.color ?? theme.colorScheme.onSurfaceVariant;
    final Color labelColor =
        theme.textTheme.bodyMedium?.color ?? theme.colorScheme.onSurface;
    return ListTileTheme(
      // 标题和行尾之间的默认间距是 16，行尾塞了「搜索 + 箭头」两个图标之后
      // 会把组名挤掉小半截。收到 4 只留一条缝，组名能多显示两个字。
      data: const ListTileThemeData(horizontalTitleGap: AppNumber.spaceSmall),
      child: ExpansionTile(
        // key 里带上「查过没有」：获取完成后换个新的 tile，它才会按
        // initiallyExpanded 展开；否则创建时是收起的就一直是收起的。
        key: ValueKey<String>('${group.id}:${state.fetched}'),
        initiallyExpanded: state.fetched,
        onExpansionChanged: (bool value) => setState(() => _expanded = value),
        // 收起时固定一行高度。原有 subtitle 会在「有/无选中项」之间把
        // 头部从一行撑成两行，这里把片名并到同一行里，minTileHeight
        // 再把标题条钉死在 widgetHeight（32）。
        title: Row(
          spacing: AppNumber.spaceSmall,
          children: <Widget>[
            // Expanded 而不是 Flexible：Flexible 只占文字的实际宽度，后面的
            // 片名会紧跟着组名停在一行中间；Expanded 把剩余宽度吃满，片名
            // 才会贴到行尾。
            const SizedBox.shrink(),
            Expanded(child: BaseText(group.label, fontSize: 13)),
            if (current != null)
              SizedBox(
                width: 96,
                child: BaseText(
                  current.label,
                  fontSize: 11,
                  color: theme.hintColor,
                ),
              ),
          ],
        ),
        // 行尾：搜索图标 + 展开箭头，两颗放在同一条 `trailing` 里。
        //
        // 之前搜索图标在标题 Row 的末尾，它和箭头之间隔着 ListTile 的
        // `horizontalTitleGap`（16，dense 下也有 12），看着被甩在行中间。
        // 挪进来之后间距只由这里的 `spacing` 决定，图标才真的贴到行尾。
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppNumber.spaceSmall,
          children: <Widget>[
            // 查过才显示：还没查时展开区已经在说「点获取查询资料」，多一个
            // 图标只会让这一行更挤。
            if (state.fetched)
              ClickIcon(
                icon: Icons.search_rounded,
                iconSize: 16,
                size: 24,
                // 不加 tooltip：和改名图标同一个理由，行太窄，悬停提示会盖住
                // 下面那一行。
                onPressed: () => showTvSearchDialog(
                  context,
                  group,
                  (String title) => ref
                      .read(tvInfoGroupsProvider.notifier)
                      .search(group.id, title),
                ),
              ),
            // 箭头自己画：`trailing` 一旦有值，ExpansionTile 就不再画它那枚
            // 默认箭头（那颗是私有 State 里的动画，外面传不进去）。展开状态
            // 从 `onExpansionChanged` 收回来，转 180° 表示「已展开」。
            AnimatedRotation(
              turns: _expanded ? 0.5 : 0,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeIn,
              // 不指定颜色 / 尺寸：颜色由上面 ExpansionTile 的 iconColor /
              // collapsedIconColor 固定，尺寸沿用行尾图标那套，和默认箭头
              // 长得一样。
              child: const Icon(Icons.expand_more),
            ),
          ],
        ),
        minTileHeight: AppNumber.widgetHeight,
        dense: true,
        iconColor: iconColor,
        collapsedIconColor: iconColor,
        textColor: labelColor,
        collapsedTextColor: labelColor,
        tilePadding: const .symmetric(horizontal: AppNumber.paddingSmall),
        childrenPadding: const .only(bottom: AppNumber.spaceSmall),

        shape: shape,
        collapsedShape: shape,
        children: _values(context),
      ),
    );
  }

  /// 展开后的内容：加载中 / 出错 / 还没查 / 没结果各一行提示，查到了就是
  /// 候选列表。重新获取时旧候选先留着，上面加一行「获取中」。
  List<Widget> _values(BuildContext context) {
    final TVGroup group = widget.group;
    final TVInfoState state = widget.state;
    final List<Widget> children = <Widget>[];
    if (state.loading) {
      children.add(
        _Hint(
          text: context.tr(AppL10n.tvFetching),
          leading: const SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(strokeWidth: 1.6),
          ),
        ),
      );
    }
    final String? error = state.error;
    if (error != null) {
      children.add(
        _Hint(
          text: error == 'NO_KEY'
              ? context.tr(AppL10n.tvNeedKey)
              : error.isEmpty
              ? context.tr(AppL10n.error)
              : error,
        ),
      );
    }
    if (!state.fetched) {
      children.add(_Hint(text: context.tr(AppL10n.tvFetchHint)));
      return children;
    }
    // 候选有了、每集标题没取到：不说一声的话，用户只会发现新名字里少了集名，
    // 不知道是季号对不上还是网络问题。
    final String? detailError = state.detailError;
    if (detailError != null) {
      children.add(
        _Hint(
          text: switch (detailError) {
            'NO_EPISODES' => context.tr(AppL10n.tvNoEpisodeInfo),
            'NO_KEY' => context.tr(AppL10n.tvNeedKey),
            _ => context.tr(
              AppL10n.tvDetailFailed,
              namedArgs: <String, String>{'reason': detailError},
            ),
          },
        ),
      );
    }
    // 出错但手上还有上一轮的候选：继续列出来。只在提示后面直接 return 的话，
    // 用户手滑打错一个字，已经挑好的结果会整批消失。
    final String? query = state.query;
    if (query != null) {
      children.add(
        _Hint(
          text: context.tr(AppL10n.tvSearchBy, namedArgs: {'query': query}),
        ),
      );
    }
    if (error != null && state.items.isEmpty) return children;
    // 电影按「片名 + 年份」降级重搜过：告诉用户原名没命中，从候选里挑第几部。
    final ({String original, String title, int part})? fallback =
        state.fallback;
    if (fallback != null) {
      children.add(
        _Hint(
          text: context.tr(
            AppL10n.tvSearchFallback,
            namedArgs: <String, String>{
              'original': fallback.original,
              'title': fallback.title,
              'part': '${fallback.part}',
            },
          ),
        ),
      );
    }
    if (state.items.isEmpty) {
      if (!state.loading) {
        children.add(_Hint(text: context.tr(AppL10n.tvNoResult)));
      }
      return children;
    }
    children.addAll(<Widget>[
      for (int i = 0; i < state.items.length; i++)
        TVInfoItem(
          info: state.items[i],
          selected: i == state.selected,
          onTap: () =>
              ref.read(tvInfoGroupsProvider.notifier).select(group.id, i),
        ),
    ]);
    return children;
  }
}

/// 提示行：还没查 / 查不到 / 出错，都用这一套灰字。
class _Hint extends StatelessWidget {
  const _Hint({required this.text, this.leading});

  final String text;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppNumber.paddingSmall,
        vertical: AppNumber.spaceSmall,
      ),
      child: Row(
        spacing: AppNumber.spaceSmall,
        children: [
          ?leading,
          if (text.isNotEmpty)
            Flexible(
              child: Text(
                text,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.hintColor,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
