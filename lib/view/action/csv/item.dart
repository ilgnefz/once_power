import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/core/update/csv.dart';
import 'package:once_power/provider/csv.dart';

/// CSV 表格里的一格：A / B 列都能直接改，失焦写回映射表并重算文件名。
class CsvDataItem extends ConsumerStatefulWidget {
  const CsvDataItem({
    super.key,
    required this.index,
    required this.flag,
    required this.text,
  });

  final int index;
  final String flag;
  final String text;

  @override
  ConsumerState<CsvDataItem> createState() => _CsvDataTileState();
}

class _CsvDataTileState extends ConsumerState<CsvDataItem> {
  late final TextEditingController controller = TextEditingController(
    text: widget.text,
  );
  final FocusNode focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    focusNode.addListener(() {
      if (!focusNode.hasFocus) onChanged(controller.text);
    });
  }

  @override
  void dispose() {
    focusNode.dispose();
    controller.dispose();
    super.dispose();
  }

  void onChanged(String v) {
    ref
        .read(cSVDataProvider.notifier)
        .updateOne(widget.index, widget.flag, v.trim());
    cSVUpdateName(ref);
  }

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        constraints: const BoxConstraints(minHeight: AppNumber.csvDataHeight),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        width: double.infinity,
        alignment: Alignment.center,
        child: TextField(
          controller: controller,
          focusNode: focusNode,
          textAlign: TextAlign.center,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            isDense: true,
            border: InputBorder.none,
          ),
          onTapOutside: (_) => focusNode.unfocus(),
          maxLines: null,
          style: const TextStyle(fontSize: 13),
        ),
      ),
    );
  }
}
