import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/constant/icon.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/core/dialog.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/widget/bottom/icon.dart';

class ExportButton extends ConsumerWidget {
  const ExportButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 空列表没有可导出的内容：置灰并禁止点击，和「撤销」按钮一个处理方式。
    final bool empty = ref.watch(fileListProvider).isEmpty;
    return BottomClickIcon(
      tip: context.tr(AppL10n.export),
      svg: AppIcons.export,
      // icon: Icons.ios_share_rounded,
      selected: false,
      disabled: empty,
      onPressed: () => showExportMenu(context),
    );
  }
}
