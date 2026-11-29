import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/provider/list.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:once_power/widget/base/text.dart';

class TopStash extends ConsumerWidget {
  const TopStash({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    List<FileInfo> stashList = ref.watch(stashListProvider);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      transitionBuilder: (Widget child, Animation<double> animation) =>
          ScaleTransition(scale: animation, child: child),
      child: stashList.isNotEmpty
          ? Badge(
              key: const ValueKey('stashBadge'),
              label: BaseText(
                stashList.length.toString(),
                fontSize: 10.0,
                color: Colors.white,
              ),
              backgroundColor: Theme.of(context).colorScheme.primary,
              child: BaseIcon(icon: CupertinoIcons.tray_fill, size: 18.0),
            )
          : const SizedBox.shrink(key: ValueKey('emptyStash')),
    );
  }
}
