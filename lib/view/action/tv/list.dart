import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/enmu/tv.dart';
import 'package:once_power/model/tv.dart';
import 'package:once_power/model/tv_info.dart';
import 'package:once_power/provider/tv.dart';
import 'package:once_power/provider/tv_info.dart';
import 'package:once_power/widget/base/text.dart';

/// 侧边栏的影视分组：一组一个 `ExpansionTile`。
///
/// 展开后是这个组查到的候选（点「获取」才有），默认选中第一条 —— 来源的
/// 相关度排序已经把最可能的放在前面，多数时候用户不用改。
class TVList extends ConsumerWidget {
  const TVList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 「其他视频」没有可查的片名，侧边栏不列；它们在内容区按父文件夹分组。
    final List<TVGroup> groups = ref
        .watch(tvGroupsProvider)
        .where((TVGroup group) => group.kind != TVKind.other)
        .toList();
    if (groups.isEmpty) return const SizedBox.shrink();
    final Map<String, TVInfoState> info = ref.watch(tvInfoGroupsProvider);
    return ListView.builder(
      shrinkWrap: true,
      itemCount: groups.length,
      padding: const .only(
        left: AppNumber.paddingMedium,
        right: AppNumber.paddingMedium,
      ),
      itemBuilder: (context, index) {
        final TVGroup group = groups[index];
        final TVInfoState state = info[group.id] ?? const TVInfoState();
        final TVInfo? current = state.current;
        final ThemeData theme = Theme.of(context);
        return ExpansionTile(
          // key 里带上「查过没有」：获取完成后换个新的 tile，它才会按
          // initiallyExpanded 展开；否则创建时是收起的就一直是收起的。
          key: ValueKey<String>('${group.id}:${state.fetched}'),
          initiallyExpanded: state.fetched,
          // 收起时固定一行高度。原有 subtitle 会在「有/无选中项」之间把
          // 头部从一行撑成两行，这里把片名并到同一行里，minTileHeight
          // 再把标题条钉死在 widgetHeight（32）。
          title: Row(
            spacing: AppNumber.spaceSmall,
            children: [
              const SizedBox.shrink(),
              Flexible(child: BaseText(group.title, fontSize: 13)),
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
          minTileHeight: AppNumber.widgetHeight,
          dense: true,
          tilePadding: const .symmetric(horizontal: AppNumber.paddingSmall),
          childrenPadding: const .only(
            left: AppNumber.paddingSmall,
            bottom: AppNumber.spaceSmall,
          ),

          shape: const Border(),
          collapsedShape: const Border(),
          children: _values(context, ref, group, state),
        );
      },
    );
  }

  /// 展开后的内容：加载中 / 出错 / 还没查 / 没结果各一行提示，查到了就是
  /// 候选列表。重新获取时旧候选先留着，上面加一行「获取中」。
  List<Widget> _values(
    BuildContext context,
    WidgetRef ref,
    TVGroup group,
    TVInfoState state,
  ) {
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
      return children;
    }
    if (!state.fetched) {
      children.add(_Hint(text: context.tr(AppL10n.tvFetchHint)));
      return children;
    }
    if (state.items.isEmpty) {
      if (!state.loading) {
        children.add(_Hint(text: context.tr(AppL10n.tvNoResult)));
      }
      return children;
    }
    children.addAll(<Widget>[
      for (int i = 0; i < state.items.length; i++)
        _InfoValue(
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

/// 一条候选：左边单选圈，右边片名 + 简介。点哪儿都算选中。
class _InfoValue extends StatelessWidget {
  const _InfoValue({
    required this.info,
    required this.selected,
    required this.onTap,
  });

  final TVInfo info;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color color = selected
        ? theme.colorScheme.primary
        : theme.textTheme.bodyMedium?.color ?? theme.colorScheme.onSurface;
    return InkWell(
      mouseCursor: SystemMouseCursors.click,
      onTap: onTap,
      child: Padding(
        padding: const .symmetric(
          horizontal: AppNumber.paddingSmall,
          vertical: 6,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppNumber.spaceSmall,
          children: [
            Padding(
              padding: const .only(top: 1),
              child: Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 16,
                color: selected ? color : theme.hintColor,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    info.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(color: color),
                  ),
                  if (info.overview != null && info.overview!.isNotEmpty)
                    Text(
                      info.overview!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.hintColor,
                      ),
                    )
                  else if (info.originalTitle != null &&
                      info.originalTitle!.isNotEmpty &&
                      info.originalTitle != info.title)
                    Text(
                      info.originalTitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.hintColor,
                      ),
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
