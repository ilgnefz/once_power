import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/date.dart';
import 'package:once_power/view/action/add.dart';
import 'package:once_power/view/action/pick.dart';

/// 底部：添加文件 + 应用修改。
class DateApply extends ConsumerWidget {
  const DateApply({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        const AddGroup(),
        SizedBox(height: AppNumber.spaceSmall),
        PickerGroup(onApply: () => updateDate(ref)),
        const SizedBox(height: 8),
      ],
    );
  }
}
