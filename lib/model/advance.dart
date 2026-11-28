import 'package:once_power/enmu/add.dart';
import 'package:once_power/enmu/advance.dart';
import 'package:once_power/enmu/date.dart';
import 'package:once_power/enmu/delete.dart';
import 'package:once_power/enmu/file.dart';
import 'package:once_power/enmu/replace.dart';

// sealed 要求子类在同一个库内，所以三个子模型是 part 而不是独立库。
part 'advance_add.dart';
part 'advance_delete.dart';
part 'advance_replace.dart';

/// 组名「全部」：菜单在这里表示对任何文件都生效，文件在这里表示不分组。
const String advanceAllGroup = 'all';

/// 一组菜单 + 名称。预设就是「把当前这串菜单存起来，下次一键套用」。
class AdvancePreset {
  const AdvancePreset({
    required this.id,
    required this.name,
    required this.menus,
  });

  final String id;
  final String name;
  final List<AdvanceMenuModel> menus;

  AdvancePreset copyWith({
    String? id,
    String? name,
    List<AdvanceMenuModel>? menus,
  }) => AdvancePreset(
    id: id ?? this.id,
    name: name ?? this.name,
    menus: menus ?? this.menus,
  );

  factory AdvancePreset.fromJson(Map<String, dynamic> json) => AdvancePreset(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    menus: <AdvanceMenuModel>[
      for (final Object? menu in json['menus'] as List<dynamic>? ?? const [])
        if (menu is Map<String, dynamic>) AdvanceMenuModel.fromJson(menu),
    ],
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'name': name,
    'menus': <Map<String, dynamic>>[
      for (final AdvanceMenuModel m in menus) m.toJson(),
    ],
  };
}

/// 一条高级菜单。
///
/// 旧版用非 final 字段 + `dynamic value`，靠运行时强转区分删除 / 添加 / 替换；
/// 这里改成 sealed：`switch` 能穷尽检查，`value` 的类型也交给了子类
/// （删除 / 添加是字符串，替换是「匹配 + 修改」两项）。
sealed class AdvanceMenuModel {
  const AdvanceMenuModel({
    required this.id,
    required this.checked,
    required this.group,
  });

  final String id;
  final bool checked;

  /// 只对同组文件生效；[advanceAllGroup] 表示不限制。
  final String group;

  AdvanceType get type;

  bool matchesGroup(String fileGroup) =>
      group == advanceAllGroup || group == fileGroup;

  AdvanceMenuModel copyWith({String? id, bool? checked, String? group});

  Map<String, dynamic> toJson();

  /// 按存档里的 `type` 分发到具体子类。
  static AdvanceMenuModel fromJson(Map<String, dynamic> json) {
    final int index = json['type'] as int? ?? 0;
    final AdvanceType type = index >= 0 && index < AdvanceType.values.length
        ? AdvanceType.values[index]
        : AdvanceType.delete;
    return switch (type) {
      AdvanceType.delete => AdvanceMenuDelete.fromJson(json),
      AdvanceType.add => AdvanceMenuAdd.fromJson(json),
      AdvanceType.replace => AdvanceMenuReplace.fromJson(json),
    };
  }
}

/// 「删 / 替换第几个匹配」的附加条件：删除和替换共用。
class AdvanceMatch {
  const AdvanceMatch({
    this.content = MatchContent.number,
    this.contentIndex = 1,
    this.position = MatchPosition.self,
    this.frontIndex = 1,
    this.behindIndex = 1,
  });

  final MatchContent content;
  final int contentIndex;
  final MatchPosition position;
  final int frontIndex;
  final int behindIndex;

  AdvanceMatch copyWith({
    MatchContent? content,
    int? contentIndex,
    MatchPosition? position,
    int? frontIndex,
    int? behindIndex,
  }) => AdvanceMatch(
    content: content ?? this.content,
    contentIndex: contentIndex ?? this.contentIndex,
    position: position ?? this.position,
    frontIndex: frontIndex ?? this.frontIndex,
    behindIndex: behindIndex ?? this.behindIndex,
  );

  factory AdvanceMatch.fromJson(Map<String, dynamic> json) => AdvanceMatch(
    content: advanceEnumAt(MatchContent.values, json['content']),
    contentIndex: json['contentIndex'] as int? ?? 1,
    position: advanceEnumAt(MatchPosition.values, json['position']),
    frontIndex: json['frontIndex'] as int? ?? 1,
    behindIndex: json['behindIndex'] as int? ?? 1,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'content': content.index,
    'contentIndex': contentIndex,
    'position': position.index,
    'frontIndex': frontIndex,
    'behindIndex': behindIndex,
  };
}

/// 存档里的枚举可能是越界的（换了版本、手改过），越界就退回第 [fallback] 项。
T advanceEnumAt<T>(List<T> values, Object? index, [int fallback = 0]) {
  final int? parsed = index is int ? index : int.tryParse('$index');
  if (parsed == null || parsed < 0 || parsed >= values.length) {
    return values[fallback.clamp(0, values.length - 1)];
  }
  return values[parsed];
}
