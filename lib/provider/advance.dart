import 'dart:async';
import 'dart:convert';

import 'package:flutter_multi_select_reorder/flutter_multi_select_reorder.dart';
import 'package:once_power/constant/key.dart';
import 'package:once_power/model/advance.dart';
import 'package:once_power/service/storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'advance.g.dart';

/// 当前的高级菜单（按执行顺序），和用户保存的预设。
///
/// 存成 JSON 字符串而不是字符串列表：菜单是嵌套结构，拆平了反而要自己
/// 定一套格式。存档坏了就当作空的 —— 高级菜单丢一条比整个面板打不开强。
///
/// `keepAlive`：重算发生在防抖定时器里，那时面板可能已经重建过一次，
/// 不能让它每次都从存储里重读一遍。
@Riverpod(keepAlive: true)
class AdvanceMenuList extends _$AdvanceMenuList {
  @override
  List<AdvanceMenuModel> build() => _readMenus(AppKeys.advanceMenus);

  void add(AdvanceMenuModel menu) => _save(<AdvanceMenuModel>[...state, menu]);

  void addAll(List<AdvanceMenuModel> menus) =>
      _save(<AdvanceMenuModel>[...state, ...menus]);

  void remove(String id) => _save(<AdvanceMenuModel>[
    for (final AdvanceMenuModel m in state)
      if (m.id != id) m,
  ]);

  /// 改一条已有菜单；找不到就当作新增。
  ///
  /// 弹窗的「确认」不关闭，用户可能在里面停留很久 —— 这期间菜单被清空过
  /// （重新选文件、换预设）的话，再确认时就查不到这个 id，直接丢掉用户刚填的
  /// 内容显然不对。
  void update(AdvanceMenuModel menu) {
    final bool exists = state.any((AdvanceMenuModel m) => m.id == menu.id);
    if (!exists) {
      add(menu);
      return;
    }
    _save(<AdvanceMenuModel>[
      for (final AdvanceMenuModel m in state)
        if (m.id == menu.id) menu else m,
    ]);
  }

  void toggle(String id) => _save(<AdvanceMenuModel>[
    for (final AdvanceMenuModel m in state)
      if (m.id == id) m.copyWith(checked: !m.checked) else m,
  ]);

  /// 批量切换：右键菜单里一次改多条，只落一次盘（[_save] 一次写完）。
  void toggleMany(Iterable<String> ids) {
    final Set<String> picked = ids.toSet();
    if (picked.isEmpty) return;
    _save(<AdvanceMenuModel>[
      for (final AdvanceMenuModel m in state)
        picked.contains(m.id) ? m.copyWith(checked: !m.checked) : m,
    ]);
  }

  /// 批量移出菜单列表。
  void removeMany(Iterable<String> ids) {
    final Set<String> picked = ids.toSet();
    if (picked.isEmpty) return;
    _save(<AdvanceMenuModel>[
      for (final AdvanceMenuModel m in state)
        if (!picked.contains(m.id)) m,
    ]);
  }

  void setGroup(String id, String group) => _save(<AdvanceMenuModel>[
    for (final AdvanceMenuModel m in state)
      if (m.id == id) m.copyWith(group: group) else m,
  ]);

  void setGroupMany(Iterable<String> ids, String group) {
    final Set<String> picked = ids.toSet();
    if (picked.isEmpty) return;
    _save(<AdvanceMenuModel>[
      for (final AdvanceMenuModel m in state)
        picked.contains(m.id) ? m.copyWith(group: group) : m,
    ]);
  }

  /// 拖动排序：`oldIndices` / `newIndices` 一一对应，算法和文件列表共用。
  void reorder(List<int> oldIndices, List<int> newIndices) =>
      _save(applyMultiReorder(state, oldIndices, newIndices));

  void setList(List<AdvanceMenuModel> menus) => _save(menus);

  void _save(List<AdvanceMenuModel> menus) {
    state = menus;
    unawaited(
      StorageService.setString(
        AppKeys.advanceMenus,
        jsonEncode(<Map<String, dynamic>>[
          for (final AdvanceMenuModel m in menus) m.toJson(),
        ]),
      ),
    );
  }
}

@Riverpod(keepAlive: true)
class AdvancePresetList extends _$AdvancePresetList {
  @override
  List<AdvancePreset> build() => _readPresets();

  /// 同名预设直接覆盖：用户点「保存」时就期望覆盖上一次的同名结果。
  void add(AdvancePreset preset) {
    final int index = state.indexWhere(
      (AdvancePreset e) => e.name == preset.name,
    );
    final List<AdvancePreset> next = List<AdvancePreset>.of(state);
    if (index == -1) {
      next.add(preset);
    } else {
      next[index] = preset;
    }
    _save(next);
  }

  void remove(String id) => _save(<AdvancePreset>[
    for (final AdvancePreset p in state)
      if (p.id != id) p,
  ]);

  /// 改名走 id 而不是名字：`add` 是按名字覆盖的，拿它改名会在列表里多出一条。
  void rename(String id, String name) => _save(<AdvancePreset>[
    for (final AdvancePreset p in state)
      if (p.id == id) p.copyWith(name: name) else p,
  ]);

  void save(List<AdvancePreset> presets) => _save(presets);

  void _save(List<AdvancePreset> presets) {
    state = presets;
    unawaited(
      StorageService.setString(
        AppKeys.advancePresets,
        jsonEncode(<Map<String, dynamic>>[
          for (final AdvancePreset p in presets) p.toJson(),
        ]),
      ),
    );
  }
}

/// 当前菜单来自哪个预设；空字符串表示「已经不是原样的某一套了」。
///
/// 只影响标题显示，但也要存：菜单列表本身是存下来的，重启后不存名字的话，
/// 面板还是那几条指令、标题却变回光秃秃的条数，用户就不知道这是哪一套。
@Riverpod(keepAlive: true)
class CurrentPresetName extends _$CurrentPresetName {
  @override
  String build() => StorageService.getString(AppKeys.presetName) ?? '';

  void update(String value) {
    if (state == value) return;
    state = value;
    unawaited(StorageService.setString(AppKeys.presetName, value));
  }

  void clear() => update('');
}

List<AdvanceMenuModel> _readMenus(String key) {
  final List<dynamic>? raw = _decode(key);
  if (raw == null) return const <AdvanceMenuModel>[];
  return <AdvanceMenuModel>[
    for (final Object? item in raw)
      if (item is Map<String, dynamic>) AdvanceMenuModel.fromJson(item),
  ];
}

List<AdvancePreset> _readPresets() {
  final List<dynamic>? raw = _decode(AppKeys.advancePresets);
  if (raw == null) return const <AdvancePreset>[];
  return <AdvancePreset>[
    for (final Object? item in raw)
      if (item is Map<String, dynamic>) AdvancePreset.fromJson(item),
  ];
}

List<dynamic>? _decode(String key) {
  final String? stored = StorageService.getString(key);
  if (stored == null || stored.isEmpty) return null;
  try {
    return jsonDecode(stored) as List<dynamic>;
  } on FormatException {
    return null;
  }
}
