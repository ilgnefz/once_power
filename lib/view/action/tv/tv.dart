import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';

import '../add.dart';
import '../pick.dart';
import 'add.dart';
import 'fetch.dart';
import 'list.dart';

class TVAction extends ConsumerWidget {
  const TVAction({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const .symmetric(vertical: AppNumber.spaceMedium),
      child: Column(
        children: [
          Expanded(child: const TVList()),
          const SizedBox(height: AppNumber.spaceSmall),
          Padding(
            padding: const .symmetric(horizontal: AppNumber.padding),
            child: Row(
              children: [
                const TVAddButton(),
                const Spacer(),
                const FetchButton(),
              ],
            ),
          ),
          const SizedBox(height: AppNumber.spaceSmall),
          const AddGroup(),
          const SizedBox(height: AppNumber.spaceSmall),
          const PickerGroup(),
        ],
      ),
    );
  }
}
