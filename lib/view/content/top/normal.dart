import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_split_pane/flutter_split_pane.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/provider/value.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/view/content/top/sort.dart';
import 'package:once_power/widget/base/text.dart';

class NormalTop extends ConsumerStatefulWidget {
  const NormalTop({super.key, required this.isOrganize});

  final bool isOrganize;

  @override
  ConsumerState<NormalTop> createState() => _NormalTopState();
}

class _NormalTopState extends ConsumerState<NormalTop> {
  /// 把存档的比例灌进 `_ratios`，但**不碰 `initialRatios`**。
  ///
  /// 双击分割线复位取的是 `controller.initialRatios`（为空才退回按视图声明算），
  /// 所以不能写成 `SplitPaneController(ratios: ...)`，也不能把比例塞进
  /// `SplitPaneView.ratio`——两者都会把「双击回到 1:1」变成「双击回到上次的
  /// 比例」。构造后单独 `setRatios` 只改当前值，复位目标仍是视图声明的均分。
  late final SplitPaneController _controller;

  @override
  void initState() {
    super.initState();
    // 上次的分割比例，没有存档时是 (1, 1) 均分。
    final (int left, int right) = ref.read(splitValuesProvider);
    final int total = left + right;
    _controller = SplitPaneController()
      ..setRatios(<double>[left / total, right / total]);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isOrganize = widget.isOrganize;
    String title = context.tr(isOrganize ? AppL10n.name : AppL10n.originName);
    String subtitle = context.tr(isOrganize ? AppL10n.folder : AppL10n.newName);
    final (int count, int total) = ref.watch(
      fileListProvider.select(
        (List<FileInfo> files) =>
            (files.where((FileInfo e) => e.checked).length, files.length),
      ),
    );
    if (ref.watch(isSwapLabelProvider)) (title, subtitle) = (subtitle, title);
    return SplitPane(
      controller: _controller,
      views: [
        SplitPaneView(
          minExtent: 100.0,
          child: Row(children: [EasyAdvanceText('$title ($count/$total)')]),
        ),
        SplitPaneView(
          minExtent: 100.0,
          child: Row(
            children: [
              Expanded(child: EasyAdvanceText(subtitle)),
              const TopSort(),
            ],
          ),
        ),
      ],
      style: SplitPaneStyle(
        idleColor: Theme.of(context).dividerColor,
        dividerThickness: 1.0,
        dividerExtent: 20.0,
        dividerSpaceEnd: AppNumber.spaceMedium,
      ),
      onRatiosCommitted: (ratios) =>
          ref.read(splitValuesProvider.notifier).update(ratios),
    );
  }
}
