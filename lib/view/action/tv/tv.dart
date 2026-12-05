import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';

import '../add.dart';
import '../pick.dart';
import 'add.dart';
import 'fetch.dart';
import 'tab.dart';

class TVAction extends ConsumerWidget {
  const TVAction({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const Padding(
      padding: .only(bottom: AppNumber.spaceMedium),
      child: Column(
        children: [
          // 和 ActionView 一样直接铺满，别套 Center：外面那层松约束会让
          // TabBarView 的宽度跟着内容走。
          Expanded(child: TVTab()),
          SizedBox(height: AppNumber.spaceSmall),
          Padding(
            padding: .symmetric(horizontal: AppNumber.padding),
            child: Row(children: [TVAddButton(), Spacer(), FetchButton()]),
          ),
          SizedBox(height: AppNumber.spaceSmall),
          AddGroup(),
          SizedBox(height: AppNumber.spaceSmall),
          PickerGroup(),
        ],
      ),
    );
  }
}
