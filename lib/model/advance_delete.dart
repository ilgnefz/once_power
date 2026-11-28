part of 'advance.dart';

/// 「删除」菜单：按文本、按位置、按字符类型，或直接把后缀去掉。
class AdvanceMenuDelete extends AdvanceMenuModel {
  const AdvanceMenuDelete({
    required super.id,
    required super.checked,
    required super.group,
    required this.mode,
    required this.value,
    required this.useRegex,
    required this.start,
    required this.length,
    required this.match,
    required this.deleteTypes,
    required this.extensionType,
    required this.fileType,
    required this.extension,
  });

  final DeleteMode mode;

  /// [DeleteMode.enter] 的匹配文本。
  final String value;
  final bool useRegex;

  /// [DeleteMode.part]：从第几个字符开始（1 起）、删几个。
  final int start;
  final int length;

  final AdvanceMatch match;

  /// [DeleteMode.type] 要删掉的字符类型。
  final Set<DeleteType> deleteTypes;

  /// [DeleteMode.extension] 删后缀的范围。
  final DeleteExtensionType extensionType;

  /// [DeleteExtensionType.type] 时只删这一类文件的后缀。
  final FileType fileType;

  /// [DeleteExtensionType.input] 时只删这个后缀。
  final String extension;

  @override
  AdvanceType get type => AdvanceType.delete;

  @override
  AdvanceMenuDelete copyWith({String? id, bool? checked, String? group}) =>
      AdvanceMenuDelete(
        id: id ?? this.id,
        checked: checked ?? this.checked,
        group: group ?? this.group,
        mode: mode,
        value: value,
        useRegex: useRegex,
        start: start,
        length: length,
        match: match,
        deleteTypes: deleteTypes,
        extensionType: extensionType,
        fileType: fileType,
        extension: extension,
      );

  factory AdvanceMenuDelete.fromJson(Map<String, dynamic> json) =>
      AdvanceMenuDelete(
        id: json['id'] as String? ?? '',
        checked: json['checked'] as bool? ?? true,
        group: json['group'] as String? ?? advanceAllGroup,
        mode: advanceEnumAt(DeleteMode.values, json['mode']),
        value: json['value'] as String? ?? '',
        useRegex: json['useRegex'] as bool? ?? false,
        start: json['start'] as int? ?? 1,
        length: json['length'] as int? ?? 1,
        match: json['match'] is Map<String, dynamic>
            ? AdvanceMatch.fromJson(json['match'] as Map<String, dynamic>)
            : const AdvanceMatch(),
        deleteTypes: <DeleteType>{
          for (final Object? item
              in json['deleteTypes'] as List<dynamic>? ?? const [])
            if (item is int && item >= 0 && item < DeleteType.values.length)
              DeleteType.values[item],
        },
        extensionType: advanceEnumAt(
          DeleteExtensionType.values,
          json['extensionType'],
        ),
        fileType: advanceEnumAt(FileType.values, json['fileType']),
        extension: json['extension'] as String? ?? '',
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
    'start': start,
    'length': length,
    'match': match.toJson(),
    'deleteTypes': <int>[for (final DeleteType t in deleteTypes) t.index],
    'extensionType': extensionType.index,
    'fileType': fileType.index,
    'extension': extension,
  };
}
