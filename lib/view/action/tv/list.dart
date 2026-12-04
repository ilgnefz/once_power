import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/enmu/tv.dart';
import 'package:once_power/model/tv.dart';
import 'package:once_power/provider/tv.dart';
import 'package:once_power/provider/tv_info.dart';

import 'empty.dart';
import 'tile.dart';

/// 侧边栏的分组列表：一组一个 [TVGroupTile]。
///
/// 「其他视频」没有可查的片名，这里不列；它们在内容区按父文件夹分组。
class TVList extends ConsumerWidget {
  const TVList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<TVGroup> groups = ref
        .watch(tvGroupsProvider)
        .where((TVGroup group) => group.kind != TVKind.other)
        .toList();
    if (groups.isEmpty) return const Empty();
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
        return TVGroupTile(
          group: group,
          state: info[group.id] ?? const TVInfoState(),
        );
      },
    );
  }
}
