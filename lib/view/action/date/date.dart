import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/model/date.dart';
import 'package:once_power/provider/date.dart';

import 'apply.dart';
import 'input.dart';
import 'interval.dart';
import 'menu.dart';
import 'title.dart';
import 'top.dart';

/// 「修改文件日期」页。三个时间各自有一行勾选框和输入框，
/// 输入框上的日历 / 时钟按钮分别弹日历与时钟选择器，
/// 年月日与时间可以分开选、互不覆盖。
class DateView extends ConsumerWidget {
  const DateView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DateProperty property = ref.watch(fileDatePropertyProvider);
    final FileDateProperty provider = ref.read(
      fileDatePropertyProvider.notifier,
    );
    const double space = AppNumber.spaceSmall;

    return SizedBox(
      // 宽度由 ActionView 统一决定（设置里可自定义），这里只撑满。
      width: double.infinity,
      child: Column(
        children: [
          const DateTop(),
          if (!Platform.isLinux) ...[
            DateTitle(
              title: context.tr(AppL10n.created),
              value: property.createdDate,
              checked: property.createdDateChecked,
              fullReplace: property.fullReplace,
              selfAdjust: property.selfAdjust,
              onChanged: (bool? value) => provider.update(
                property.copyWith(createdDateChecked: value ?? false),
              ),
            ),
            TimeInput(
              hint: context.tr(AppL10n.dateHint),
              value: property.createdDate,
              onChanged: (String value) =>
                  provider.update(property.copyWith(createdDate: value)),
            ),
            SizedBox(height: space),
          ],
          DateTitle(
            title: context.tr(AppL10n.modified),
            value: property.modifiedDate,
            checked: property.modifiedDateChecked,
            fullReplace: property.fullReplace,
            selfAdjust: property.selfAdjust,
            onChanged: (bool? value) => provider.update(
              property.copyWith(modifiedDateChecked: value ?? false),
            ),
          ),
          TimeInput(
            hint: context.tr(AppL10n.dateHint),
            value: property.modifiedDate,
            onChanged: (String value) =>
                provider.update(property.copyWith(modifiedDate: value)),
          ),
          SizedBox(height: space),
          DateTitle(
            title: context.tr(AppL10n.accessed),
            value: property.accessedDate,
            checked: property.accessedDateChecked,
            fullReplace: property.fullReplace,
            selfAdjust: property.selfAdjust,
            onChanged: (bool? value) => provider.update(
              property.copyWith(accessedDateChecked: value ?? false),
            ),
          ),
          TimeInput(
            hint: context.tr(AppL10n.dateHint),
            value: property.accessedDate,
            onChanged: (String value) =>
                provider.update(property.copyWith(accessedDate: value)),
          ),
          SizedBox(height: AppNumber.spaceMedium),
          IntervalGroup(property: property, provider: provider),
          SizedBox(height: space),
          MenuGroup(property: property, provider: provider),
          SizedBox(height: space),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppNumber.padding),
            // 三条说明靠 \n 换行，必须用原生 Text 自动多行 + 软换行；
            // BaseText 默认 maxLines:1 / ellipsis 会把它们挤成一行截断。
            child: Text(
              context.tr(AppL10n.dateNote),
              softWrap: true,
              style: const TextStyle(fontSize: 13, color: Color(0xFF666666)),
            ),
          ),
          const Spacer(),
          const DateApply(),
        ],
      ),
    );
  }
}
