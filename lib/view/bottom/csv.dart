import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/icon.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/core/file_dialog.dart';
import 'package:once_power/core/mode.dart';
import 'package:once_power/core/notification.dart';
import 'package:once_power/core/update/csv.dart';
import 'package:once_power/enmu/app.dart';
import 'package:once_power/model/csv.dart';
import 'package:once_power/provider/csv.dart';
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
      onPressed: () async {
        // 整理模式下不允许上传 CSV（对齐旧项目）：那里是搬文件夹，不靠名字。
        if (ref.read(currentModeProvider).isOrganize) {
          showCSVWarningNotification();
          return;
        }
        // 影视模式 / 修改日期和 CSV 改名互斥：切过来先把那两种关掉。
        switchToCSV(ref);
        final String? path = await pickFile(
          extensions: const <String>['txt', 'csv'],
        );
        if (path == null) return;
        final String content;
        try {
          content = await File(path).readAsString();
        } catch (_) {
          // 非 UTF-8 编码会在这里抛出来，和解析失败走同一条提示。
          showCSVDecodeErrorNotification();
          return;
        }
        final List<CSVRenameInfo> list = decodeCSVData(content);
        if (list.isEmpty) return;
        ref.read(cSVDataProvider.notifier).update(list);
        cSVUpdateName(ref);
      },
    );
  }
}
