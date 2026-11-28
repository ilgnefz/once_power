part of 'advance.dart';

/// 「替换」菜单。`value` 固定是两项：`[匹配, 修改]`。
class AdvanceMenuReplace extends AdvanceMenuModel {
  const AdvanceMenuReplace({
    required super.id,
    required super.checked,
    required super.group,
    required this.mode,
    required this.value,
    required this.useRegex,
    required this.matchExtension,
    required this.start,
    required this.length,
    required this.match,
    required this.fillPosition,
    required this.convertType,
    required this.swap,
    required this.wordSpacing,
  });

  final ReplaceMode mode;
  final List<String> value;
  final bool useRegex;

  /// 同一套规则也作用到后缀上。
  final bool matchExtension;

  /// [ReplaceMode.part]：从第几个字符开始（1 起）、替换几个。
  final int start;
  final int length;

  final AdvanceMatch match;
  final FillPosition fillPosition;
  final ConvertType convertType;
  final AdvanceSwap swap;

  /// [ReplaceMode.inserter] 用什么把单词连起来。
  final String wordSpacing;

  /// 匹配文本；越界当作空串。
  String get matchText => value.isNotEmpty ? value[0] : '';

  /// 修改文本（或格式模式的填充字符）；越界当作空串。
  String get modifyText => value.length > 1 ? value[1] : '';

  @override
  AdvanceType get type => AdvanceType.replace;

  @override
  AdvanceMenuReplace copyWith({String? id, bool? checked, String? group}) =>
      AdvanceMenuReplace(
        id: id ?? this.id,
        checked: checked ?? this.checked,
        group: group ?? this.group,
        mode: mode,
        value: value,
        useRegex: useRegex,
        matchExtension: matchExtension,
        start: start,
        length: length,
        match: match,
        fillPosition: fillPosition,
        convertType: convertType,
        swap: swap,
        wordSpacing: wordSpacing,
      );

  factory AdvanceMenuReplace.fromJson(Map<String, dynamic> json) =>
      AdvanceMenuReplace(
        id: json['id'] as String? ?? '',
        checked: json['checked'] as bool? ?? true,
        group: json['group'] as String? ?? advanceAllGroup,
        mode: advanceEnumAt(ReplaceMode.values, json['mode']),
        value: <String>[
          for (final Object? item
              in json['value'] as List<dynamic>? ?? const [])
            if (item is String) item,
        ],
        useRegex: json['useRegex'] as bool? ?? false,
        matchExtension: json['matchExtension'] as bool? ?? false,
        start: json['start'] as int? ?? 1,
        length: json['length'] as int? ?? 1,
        match: json['match'] is Map<String, dynamic>
            ? AdvanceMatch.fromJson(json['match'] as Map<String, dynamic>)
            : const AdvanceMatch(),
        fillPosition: advanceEnumAt(FillPosition.values, json['fillPosition']),
        convertType: advanceEnumAt(ConvertType.values, json['convertType']),
        swap: json['swap'] is Map<String, dynamic>
            ? AdvanceSwap.fromJson(json['swap'] as Map<String, dynamic>)
            : const AdvanceSwap(),
        wordSpacing: json['wordSpacing'] as String? ?? '',
      );

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{
    'type': type.index,
    'id': id,
    'checked': checked,
    'group': group,
    'mode': mode.index,
    'value': value,
    'useRegex': useRegex,
    'matchExtension': matchExtension,
    'start': start,
    'length': length,
    'match': match.toJson(),
    'fillPosition': fillPosition.index,
    'convertType': convertType.index,
    'swap': swap.toJson(),
    'wordSpacing': wordSpacing,
  };
}

/// 前后段互换（`SwapType.custom`）的配置。
class AdvanceSwap {
  const AdvanceSwap({
    this.type = SwapType.reverse,
    this.index = 1,
    this.separator = '',
    this.all = false,
  });

  final SwapType type;

  /// 以哪个分隔符为界，1 起。
  final int index;
  final String separator;

  /// 交换左右两半，而不是只换相邻两段。
  final bool all;

  AdvanceSwap copyWith({
    SwapType? type,
    int? index,
    String? separator,
    bool? all,
  }) => AdvanceSwap(
    type: type ?? this.type,
    index: index ?? this.index,
    separator: separator ?? this.separator,
    all: all ?? this.all,
  );

  factory AdvanceSwap.fromJson(Map<String, dynamic> json) => AdvanceSwap(
    type: advanceEnumAt(SwapType.values, json['type']),
    index: json['index'] as int? ?? 1,
    separator: json['separator'] as String? ?? '',
    all: json['all'] as bool? ?? false,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'type': type.index,
    'index': index,
    'separator': separator,
    'all': all,
  };
}
