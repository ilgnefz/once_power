import 'dart:async';

import 'package:flutter_dropdown/flutter_dropdown.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/key.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/enmu/date.dart';
import 'package:once_power/enmu/organize.dart';
import 'package:once_power/service/storage.dart';
import 'package:once_power/widget/base/dropdown.dart';

final List<DateType> _dateTypes = [
  DateType.created,
  DateType.modified,
  DateType.accessed,
  DateType.exif,
];

class DateGroup extends StatefulWidget {
  const DateGroup({super.key});

  @override
  State<DateGroup> createState() => _DateGroupState();
}

class _DateGroupState extends State<DateGroup> {
  DateType dateType = .created;
  OrganizeDate organizeDate = .ymd;
  OrganizeDateSeparate organizeDateSeparate = .none;

  @override
  void initState() {
    super.initState();
    // 存档里的 index 可能是旧版本写的（枚举顺序变过），越界就落回第一项，
    // 不然一进页面就 RangeError。
    dateType = _pickDate(
      _dateTypes,
      StorageService.getInt(AppKeys.organizeDateType),
    );
    organizeDate = _pickDate(
      OrganizeDate.values,
      StorageService.getInt(AppKeys.organizeDate),
    );
    organizeDateSeparate = _pickDate(
      OrganizeDateSeparate.values,
      StorageService.getInt(AppKeys.organizeDateSeparate),
    );
  }

  /// 读存档里的枚举下标；越界 / 没存过都给第一项。
  static T _pickDate<T>(List<T> values, int? index) =>
      values[index != null && index >= 0 && index < values.length ? index : 0];

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    return Padding(
      padding: const .symmetric(horizontal: AppNumber.padding),
      child: Row(
        spacing: AppNumber.spaceSmall,
        children: [
          EasyTextDropdown<DateType>(
            value: dateType,
            items: _dateTypes
                .map((e) => TextDropdownItem(e, label: e.label))
                .toList(),
            onChanged: (value) => setState(() {
              dateType = value;
              int index = _dateTypes.indexOf(value);
              unawaited(StorageService.setInt(AppKeys.organizeDateType, index));
            }),
            width: 104,
          ),
          EasyTextDropdown<OrganizeDate>(
            value: organizeDate,
            items: OrganizeDate.values
                .map((e) => TextDropdownItem(e, label: e.label))
                .toList(),
            onChanged: (value) => setState(() {
              organizeDate = value;
              int index = OrganizeDate.values.indexOf(value);
              unawaited(StorageService.setInt(AppKeys.organizeDate, index));
            }),
            width: 88,
          ),
          EasyTextDropdown<OrganizeDateSeparate>(
            value: organizeDateSeparate,
            items: OrganizeDateSeparate.values
                .map((e) => TextDropdownItem(e, label: e.label))
                .toList(),
            onChanged: (value) => setState(() {
              organizeDateSeparate = value;
              int index = OrganizeDateSeparate.values.indexOf(value);
              unawaited(
                StorageService.setInt(AppKeys.organizeDateSeparate, index),
              );
            }),
            width: 96,
          ),
        ],
      ),
    );
  }
}
