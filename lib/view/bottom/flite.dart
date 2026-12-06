import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/constant/icon.dart';
import 'package:once_power/widget/bottom/icon.dart';

class FliteList extends ConsumerWidget {
  const FliteList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BottomClickIcon(
      tip: '筛选',
      svg: AppIcons.fliteList,
      onPressed: () {},
    );
  }
}
