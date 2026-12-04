part of 'advance.dart';

/// 「添加」菜单：在名字里插入一段内容。
class const AdvanceMenuAdd({
  required super.id,
  required super.checked,
  required super.group,
  required final AddMode mode,

  /// [AddMode.enter] 时插入的固定文本。
  required final String value,
  required final AdvanceDate date,
  required final AdvanceMetaData meta,
  required final AdvanceIndex index,
  required final int randomLength,

  /// 随机字符的来源：`a-z` / `A-Z` / `0-9` 这类区间，或自定义字符本身。
  required final List<String> randomValue,
  required final AddPosition position,

  /// 从名字的哪一端数第几个字符处插入（1 起）。
  required final int positionIndex,
}) extends AdvanceMenuModel {
  @override
  AdvanceType get type => AdvanceType.add;

  @override
  AdvanceMenuAdd copyWith({String? id, bool? checked, String? group}) =>
      AdvanceMenuAdd(
        id: id ?? this.id,
        checked: checked ?? this.checked,
        group: group ?? this.group,
        mode: mode,
        value: value,
        date: date,
        meta: meta,
        index: index,
        randomLength: randomLength,
        randomValue: randomValue,
        position: position,
        positionIndex: positionIndex,
      );

  factory AdvanceMenuAdd.fromJson(Map<String, dynamic> json) => AdvanceMenuAdd(
    id: json['id'] as String? ?? '',
    checked: json['checked'] as bool? ?? true,
    group: json['group'] as String? ?? advanceAllGroup,
    mode: advanceEnumAt(AddMode.values, json['mode']),
    value: json['value'] as String? ?? '',
    date: json['date'] is Map<String, dynamic>
        ? AdvanceDate.fromJson(json['date'] as Map<String, dynamic>)
        : const AdvanceDate(),
    meta: json['meta'] is Map<String, dynamic>
        ? AdvanceMetaData.fromJson(json['meta'] as Map<String, dynamic>)
        : const AdvanceMetaData(),
    index: json['index'] is Map<String, dynamic>
        ? AdvanceIndex.fromJson(json['index'] as Map<String, dynamic>)
        : const AdvanceIndex(),
    randomLength: json['randomLength'] as int? ?? 1,
    randomValue: <String>[
      for (final Object? item
          in json['randomValue'] as List<dynamic>? ?? const [])
        if (item is String) item,
    ],
    position: advanceEnumAt(AddPosition.values, json['position']),
    positionIndex: json['positionIndex'] as int? ?? 1,
  );

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{
    'type': type.index,
    'id': id,
    'checked': checked,
    'group': group,
    'mode': mode.index,
    'value': value,
    'date': date.toJson(),
    'meta': meta.toJson(),
    'index': index.toJson(),
    'randomLength': randomLength,
    'randomValue': randomValue,
    'position': position.index,
    'positionIndex': positionIndex,
  };
}

/// 日期片段的拼装方式。
class const AdvanceDate({
  final DateType type = DateType.created,
  final DateStyle dateStyle = DateStyle.none,
  final WeekdayStyle weekdayStyle = WeekdayStyle.hidden,
  final TimeStyle timeStyle = TimeStyle.hidden,
  final DateSeparate dateSeparate = DateSeparate.none,

  /// [DateSeparate.custom] 时用的分隔符。
  final String separate = '',
}) {
  AdvanceDate copyWith({
    DateType? type,
    DateStyle? dateStyle,
    WeekdayStyle? weekdayStyle,
    TimeStyle? timeStyle,
    DateSeparate? dateSeparate,
    String? separate,
  }) => AdvanceDate(
    type: type ?? this.type,
    dateStyle: dateStyle ?? this.dateStyle,
    weekdayStyle: weekdayStyle ?? this.weekdayStyle,
    timeStyle: timeStyle ?? this.timeStyle,
    dateSeparate: dateSeparate ?? this.dateSeparate,
    separate: separate ?? this.separate,
  );

  factory AdvanceDate.fromJson(Map<String, dynamic> json) => AdvanceDate(
    type: advanceEnumAt(DateType.values, json['type']),
    dateStyle: advanceEnumAt(DateStyle.values, json['dateStyle'], 1),
    weekdayStyle: advanceEnumAt(WeekdayStyle.values, json['weekdayStyle']),
    timeStyle: advanceEnumAt(TimeStyle.values, json['timeStyle']),
    dateSeparate: advanceEnumAt(DateSeparate.values, json['dateSeparate']),
    separate: json['separate'] as String? ?? '',
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'type': type.index,
    'dateStyle': dateStyle.index,
    'weekdayStyle': weekdayStyle.index,
    'timeStyle': timeStyle.index,
    'dateSeparate': dateSeparate.index,
    'separate': separate,
  };
}

/// 音视频元数据：只对带标签的文件有值，其余的取到空串。
class const AdvanceMetaData({
  final MetaDataType type = MetaDataType.title,
  final String prefix = '',
  final String suffix = '',
}) {
  AdvanceMetaData copyWith({
    MetaDataType? type,
    String? prefix,
    String? suffix,
  }) => AdvanceMetaData(
    type: type ?? this.type,
    prefix: prefix ?? this.prefix,
    suffix: suffix ?? this.suffix,
  );

  factory AdvanceMetaData.fromJson(Map<String, dynamic> json) =>
      AdvanceMetaData(
        type: advanceEnumAt(MetaDataType.values, json['type']),
        prefix: json['prefix'] as String? ?? '',
        suffix: json['suffix'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'type': type.index,
    'prefix': prefix,
    'suffix': suffix,
  };
}

/// 序号：起点、步长、位数，以及「按什么分别计数」。
class const AdvanceIndex({
  /// 补零后的位数（UI 上的「位数」）。
  final int width = 1,
  final int start = 0,
  final int step = 1,

  /// 分组还是全局递增；非 [IndexRule.none] 时每组各从 [start] 数起。
  final IndexRule rule = IndexRule.none,

  /// [IndexRule.date] 用哪个时间分组。
  final DateType dateType = DateType.created,
}) {
  AdvanceIndex copyWith({
    int? width,
    int? start,
    int? step,
    IndexRule? rule,
    DateType? dateType,
  }) => AdvanceIndex(
    width: width ?? this.width,
    start: start ?? this.start,
    step: step ?? this.step,
    rule: rule ?? this.rule,
    dateType: dateType ?? this.dateType,
  );

  factory AdvanceIndex.fromJson(Map<String, dynamic> json) => AdvanceIndex(
    width: json['width'] as int? ?? 1,
    start: json['start'] as int? ?? 0,
    step: json['step'] as int? ?? 1,
    rule: advanceEnumAt(IndexRule.values, json['rule']),
    dateType: advanceEnumAt(DateType.values, json['dateType']),
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'width': width,
    'start': start,
    'step': step,
    'rule': rule.index,
    'dateType': dateType.index,
  };
}
