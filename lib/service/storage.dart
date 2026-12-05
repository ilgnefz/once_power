import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static late final SharedPreferences _prefs;

  static Future<bool> remove(String key) => _prefs.remove(key);

  static Future<bool> clear() async => await _prefs.clear();

  /// 只保留 [keep] 里的键，其余全删，返回删掉了几个。
  ///
  /// SharedPreferences 没有「批量删一批指定键」的接口，只能一个个 remove；
  /// 先把要删的收成列表再删，别边遍历边改集合。
  static Future<int> removeAllExcept(Set<String> keep) async {
    final List<String> removable = _prefs
        .getKeys()
        .where((String key) {
          return !keep.contains(key);
        })
        .toList(growable: false);
    for (final String key in removable) {
      await _prefs.remove(key);
    }
    return removable.length;
  }

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  static Future<bool> setString(String key, String value) async =>
      await _prefs.setString(key, value);

  static String? getString(String key) => _prefs.getString(key);

  static Future<bool> setBool(String key, bool value) async =>
      await _prefs.setBool(key, value);

  static bool? getBool(String key) => _prefs.getBool(key);
  static bool getBoolDefault(String key) => _prefs.getBool(key) ?? false;

  static Future<bool> setInt(String key, int value) async =>
      await _prefs.setInt(key, value);

  static int? getInt(String key) => _prefs.getInt(key);

  /// 存取枚举：统一存枚举在 [values] 里的下标。
  ///
  /// 读的时候夹在合法区间内 —— 存档里是旧版本留下的越界值（枚举少了项、
  /// 手工改过配置文件）时，`values[stored]` 会直接 RangeError 把整个页面炸掉，
  /// 退回 [fallback]（默认第一项）更安全。
  static T getEnum<T extends Enum>(String key, List<T> values, {T? fallback}) {
    final int? index = _prefs.getInt(key);
    if (index == null || index < 0 || index >= values.length) {
      return fallback ?? values.first;
    }
    return values[index];
  }

  static Future<bool> setEnum<T extends Enum>(
    String key,
    List<T> values,
    T value,
  ) => setInt(key, values.indexOf(value));

  static Future<bool> setDouble(String key, double value) async =>
      await _prefs.setDouble(key, value);

  static double? getDouble(String key) => _prefs.getDouble(key);

  static Future<bool> setStringList(String key, List<String> value) async =>
      await _prefs.setStringList(key, value);

  static List<String> getStringList(String key) {
    List<String>? value = _prefs.getStringList(key);
    return value ?? [];
  }

  /// 存取枚举集合：统一存枚举 index 的字符串，兼容旧版数据格式。
  static Future<bool> setEnumSet<T extends Enum>(String key, Set<T> values) =>
      setStringList(key, values.map((e) => e.index.toString()).toList());

  /// 读取枚举集合：按 [values] 的顺序还原，跳过已失效的 index；
  /// 从未存过或数据全失效时回退到 [fallback]。
  static Set<T> getEnumSet<T extends Enum>(
    String key,
    List<T> values, {
    Set<T>? fallback,
  }) {
    final List<String>? stored = _prefs.getStringList(key);
    if (stored == null) return fallback ?? <T>{};
    final Set<T> result = <T>{};
    for (final String item in stored) {
      final int? index = int.tryParse(item);
      if (index != null && index >= 0 && index < values.length) {
        result.add(values[index]);
      }
    }
    return result.isEmpty ? (fallback ?? <T>{}) : result;
  }

  /* ------------------------------ 映射 ------------------------------ */

  /// 读取「名字 → 文件夹」这类映射（组名 → 文件夹、文件类型 → 文件夹）。
  ///
  /// SharedPreferences 没有 map 类型，旧版靠插件自带的 getStringMap；这里统一
  /// 编码成一个 JSON 对象存字符串。存档坏了就当空表：整理时少一个组文件夹，
  /// 比整个功能崩掉好。
  static Map<String, String> getStringMap(String key) {
    final String? raw = _prefs.getString(key);
    if (raw == null || raw.isEmpty) return <String, String>{};
    try {
      final Object? value = jsonDecode(raw);
      if (value is! Map) return <String, String>{};
      return <String, String>{
        for (final MapEntry<Object?, Object?> entry in value.entries)
          '${entry.key}': entry.value is String ? entry.value! as String : '',
      };
    } catch (_) {
      return <String, String>{};
    }
  }

  static Future<bool> setStringMap(String key, Map<String, String> value) =>
      setString(key, jsonEncode(value));
}
