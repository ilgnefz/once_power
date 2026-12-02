import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';

import '../add.dart';
import '../pick.dart';

class TVAction extends StatelessWidget {
  const TVAction({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const .symmetric(vertical: AppNumber.spaceMedium),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Image.file(
                File(r'C:\Users\ilgnefz\Pictures\Camera Roll\image (81).webp'),
              ),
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
