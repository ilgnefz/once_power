import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/icon.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/core/mode.dart';
import 'package:once_power/core/notification.dart';
import 'package:once_power/core/update/csv.dart';
import 'package:once_power/enmu/app.dart';
import 'package:once_power/model/csv.dart';
import 'package:once_power/provider/csv.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/provider/switch.dart';
import 'package:once_power/widget/bottom/icon.dart';

class CSVButton extends ConsumerWidget {
  const CSVButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BottomClickIcon(
      tip: context.tr(AppL10n.csv),
      svg: AppIcons.csv,
      selected: ref.watch(cSVDataProvider).isNotEmpty,
      onPressed: () {
        // 整理模式下不允许上传 CSV（对齐旧项目）：那里是搬文件夹，不靠名字。
        if (ref.read(currentModeProvider).isOrganize) {
          showCSVWarningNotification();
          return;
        }
        // 影视模式 / 修改日期和 CSV 改名互斥：切过来先把那两种关掉。
        switchToCSV(ref);
        // 选文件暂时没接：先用当前勾选文件造一份假数据走完整链路。
        final String content = fakeCSVContent(ref.read(fileListProvider));
        final List<CSVRenameInfo> list = decodeCSVData(content);
        if (list.isEmpty) return;
        ref.read(cSVDataProvider.notifier).update(list);
        cSVUpdateName(ref);
      },
    );
  }
}
