import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/widget/action/input.dart';

class TVSearch extends StatelessWidget {
  const TVSearch({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const .symmetric(horizontal: AppNumber.padding),
      child: EasyInput(hintText: '请输入搜索内容', onChanged: (value) => print(value)),
    );
  }
}
