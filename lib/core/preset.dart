import 'dart:convert';

import 'package:once_power/model/advance.dart';
import 'package:once_power/src/rust/api/simple.dart';

/// 预设的分享格式。
///
/// 一行文本，例如：
///
/// ```
/// ONCEPOWER-PRESET:1:7f3a91c2:eyJhcHAiOiJvbmNlX3Bvd2VyIiwidmVyc2lvbiI6MX0
/// ```
///
/// 四段分别是：
/// - `ONCEPOWER-PRESET`：软件标识。别人贴过来时一眼能看出是什么，也是判断
///   「是不是本软件的预设」的第一道关；
/// - `1`：格式版本。将来结构变了按它分流，旧版软件读到新版本会明确拒绝，
///   而不是把字段错位地读进来；
/// - `7f3a91c2`：载荷的 CRC32。复制时少一段、被聊天工具把标点替换掉，
///   都能在解码前发现；
/// - 最后是 base64url（去掉 `=` 填充）的 JSON。JSON 里还有一层 `app` 字段，
///   防止有人只抄了后半截就直接当预设用。
///
/// 解析对空白宽容：换行、缩进、聊天软件插进来的空格都会先剥掉，所以整段
/// 复制成多行也能读。也接受手写的纯 JSON（同样要求带 `app` 字段）。
class PresetCodec {
  const PresetCodec._();

  /// 软件标识，出现在文本开头，也写在 JSON 的 `app` 字段里。
  static const String magic = 'ONCEPOWER-PRESET';
  static const String app = 'once_power';

  /// 当前格式版本。
  static const int version = 1;

  /// 把预设编码成一段可以直接发给别人的文本。
  static String encode(List<AdvancePreset> presets) {
    final String body = jsonEncode(<String, dynamic>{
      'app': app,
      'version': version,
      'presets': <Map<String, dynamic>>[
        for (final AdvancePreset preset in presets) preset.toJson(),
      ],
    });
    final String payload = _base64Url(utf8.encode(body));
    return '$magic:$version:${crc32(payload)}:$payload';
  }

  /// 解析一段预设文本，失败时给出可翻译的原因。
  static PresetDecode decode(String text) {
    final String raw = text.replaceAll(RegExp(r'\s'), '');
    if (raw.isEmpty) return const PresetDecode.fail(PresetError.empty);

    // 手写的纯 JSON：字段一样要求，省得自己拼 base64。
    if (raw.startsWith('{')) {
      try {
        return _body(raw);
      } on FormatException {
        return const PresetDecode.fail(PresetError.broken);
      } catch (_) {
        return const PresetDecode.fail(PresetError.broken);
      }
    }

    // 对方可能连着「给你预设：…」一起发过来，从标识处截断即可；
    // 标识前面的内容不参与校验，后面的内容（哪怕多了几个字）会让 CRC 对不上。
    final int begin = raw.toUpperCase().indexOf(magic);
    if (begin < 0) return const PresetDecode.fail(PresetError.notPreset);
    final List<String> parts = raw.substring(begin).split(':');
    if (parts.length < 4) {
      return const PresetDecode.fail(PresetError.notPreset);
    }
    final int? parsed = int.tryParse(parts[1]);
    if (parsed == null) return const PresetDecode.fail(PresetError.notPreset);
    if (parsed != version) {
      return PresetDecode.fail(PresetError.version, version: parsed);
    }
    if (parts[2].toLowerCase() != crc32(parts[3])) {
      return const PresetDecode.fail(PresetError.broken);
    }
    try {
      return _body(_fromBase64Url(parts[3]));
    } catch (_) {
      return const PresetDecode.fail(PresetError.broken);
    }
  }

  static PresetDecode _body(String body) {
    final Object? json = jsonDecode(body);
    if (json is! Map<String, dynamic>) {
      return const PresetDecode.fail(PresetError.notPreset);
    }
    if (json['app'] != app) {
      return const PresetDecode.fail(PresetError.notPreset);
    }
    final Object? list = json['presets'];
    if (list is! List) return const PresetDecode.fail(PresetError.broken);

    final List<AdvancePreset> presets = <AdvancePreset>[];
    for (final Object? item in list) {
      if (item is! Map<String, dynamic>) {
        return const PresetDecode.fail(PresetError.broken);
      }
      // 没名字的预设没法在列表里选中，直接跳过而不是整段失败。
      if ('${item['name'] ?? ''}'.trim().isEmpty) {
        continue;
      }
      try {
        presets.add(AdvancePreset.fromJson(item));
      } catch (_) {
        return const PresetDecode.fail(PresetError.broken);
      }
    }
    if (presets.isEmpty) return const PresetDecode.fail(PresetError.none);
    return PresetDecode.ok(presets);
  }

  static String _base64Url(List<int> bytes) =>
      base64Url.encode(bytes).replaceAll('=', '');

  static String _fromBase64Url(String payload) {
    final String padded = switch (payload.length % 4) {
      2 => '$payload==',
      3 => '$payload=',
      _ => payload,
    };
    return utf8.decode(base64Url.decode(padded));
  }
}

/// CRC32（IEEE 802.3 的多项式，和 zip、png 用的是同一个），8 位小写十六进制。
///
/// 不用引入 `crypto` 之类的依赖：这里只需要「粘贴时被改过」能发现，不需要
/// 防篡改。
String crc32(String text) {
  int crc = 0xFFFFFFFF;
  for (final int byte in utf8.encode(text)) {
    crc ^= byte;
    for (int bit = 0; bit < 8; bit++) {
      crc = (crc & 1) == 1 ? (crc >> 1) ^ 0xEDB88320 : crc >> 1;
    }
  }
  return ((crc ^ 0xFFFFFFFF) & 0xFFFFFFFF).toRadixString(16).padLeft(8, '0');
}

/// 解析失败的原因。文案留给 UI 翻译，core 里不放 `tr`。
enum PresetError {
  /// 什么都没填。
  empty,

  /// 没有 `ONCEPOWER-PRESET` 标识、不是 Map、或 `app` 字段对不上。
  notPreset,

  /// 版本比当前软件新（或压根不是数字）。
  version,

  /// 校验和对不上、base64 解不开、JSON 结构不对。
  broken,

  /// 结构没问题，但没有一条能用的预设。
  none,
}

/// [PresetCodec.decode] 的结果。
class PresetDecode {
  const PresetDecode.ok(this.presets) : error = null, version = 0;

  const PresetDecode.fail(this.error, {this.version = 0})
    : presets = const <AdvancePreset>[];

  final List<AdvancePreset> presets;
  final PresetError? error;

  /// 出错时的格式版本，只在 [PresetError.version] 时有意义。
  final int version;

  bool get ok => error == null;
}

/// 导入结果：合并后的完整列表 + 统计。
class PresetMerge {
  const PresetMerge({
    required this.presets,
    required this.added,
    required this.skipped,
  });

  final List<AdvancePreset> presets;
  final int added;
  final int skipped;
}

/// 把导入的预设合进本地列表。
///
/// - 名字空着的已在解析时丢掉；
/// - 同名且内容一致 → 视为重复导入，跳过；
/// - 同名但内容不同 → 保留两条，新来的加 `(2)`、`(3)` 后缀；
/// - id 一律换成本地的：对方机器上的 id 在这边没有任何意义，留着还可能和
///   已有预设撞上。
PresetMerge mergePresets(
  List<AdvancePreset> existing,
  List<AdvancePreset> incoming,
) {
  final List<AdvancePreset> next = List<AdvancePreset>.of(existing);
  int added = 0;
  int skipped = 0;
  for (final AdvancePreset preset in incoming) {
    final int same = next.indexWhere(
      (AdvancePreset e) => e.name == preset.name,
    );
    if (same != -1 && _signature(next[same]) == _signature(preset)) {
      skipped++;
      continue;
    }
    next.add(
      preset.copyWith(
        id: generateId(),
        name: same == -1 ? preset.name : _freeName(next, preset.name),
      ),
    );
    added++;
  }
  return PresetMerge(presets: next, added: added, skipped: skipped);
}

/// 内容指纹：忽略 id，只比菜单本身。
///
/// 同一份预设在不同机器上 id 必然不同，拿 id 参与比较会把重复导入误判成
/// 「内容不同」。
String _signature(AdvancePreset preset) => jsonEncode(<Map<String, dynamic>>[
  for (final AdvanceMenuModel menu in preset.menus) menu.toJson()..remove('id'),
]);

String _freeName(List<AdvancePreset> list, String base) {
  final Set<String> used = <String>{for (final AdvancePreset p in list) p.name};
  for (int i = 2; ; i++) {
    final String candidate = '$base ($i)';
    if (!used.contains(candidate)) return candidate;
  }
}
