import 'dart:typed_data';

import 'package:once_power/src/rust/api/collate.dart' as rust;

/// 名字 → 排序键。重算一次列表要查几万次，缓存下来才不至于每次勾选都卡一下。
///
/// 排序键只跟名字本身有关（locale 固定、数字自然序固定），所以重命名、
/// 改勾选、换排序方式都不需要失效。
final Map<String, Uint8List> _keys = <String, Uint8List>{};

/// 上限只是防止用户反复拖入完全不同的文件名把内存慢慢吃光。
/// 超过时只保留本批用到的键 —— 整张清空会让本批已有的键变空，
/// 这一轮排序就直接乱掉。
const int _cacheLimit = 200000;

/// 取一批名字的排序键，顺序与 [names] 一一对应。
///
/// 只把缓存里缺的交给 Rust 批量生成 —— 单个文件跨一次 FFI 会把排序变成
/// 几十万次调用的灾难。
List<Uint8List> collationKeys(List<String> names) {
  final List<String> missing = <String>[
    for (final String name in names)
      if (!_keys.containsKey(name)) name,
  ];
  if (missing.isNotEmpty) {
    final List<Uint8List> computed = rust.collationKeys(names: missing);
    if (computed.length == missing.length) {
      for (int i = 0; i < missing.length; i++) {
        _keys[missing[i]] = computed[i];
      }
    }
    if (_keys.length > _cacheLimit) {
      final Map<String, Uint8List> keep = <String, Uint8List>{
        for (final String name in names)
          if (_keys.containsKey(name)) name: _keys[name]!,
      };
      _keys
        ..clear()
        ..addAll(keep);
    }
  }
  return <Uint8List>[
    for (final String name in names) _keys[name] ?? Uint8List(0),
  ];
}

/// 按字节比较两个排序键。
///
/// ICU 的排序键就是设计成 memcmp 直接可比的：前缀相同则短的在前，
/// 所以末尾比长度即可，不用还原成字符串。
int compareCollationKeys(Uint8List a, Uint8List b) {
  final int length = a.length < b.length ? a.length : b.length;
  for (int i = 0; i < length; i++) {
    final int diff = a[i] - b[i];
    if (diff != 0) return diff;
  }
  return a.length - b.length;
}

/// 名字的脚本分组：0 = 非 CJK，1 = CJK（汉字 / 假名 / 谚文）。
///
/// 只服务「英文名排在最前」这个开关。ICU4X 的脚本重排（`kr`）是 datagen 阶段
/// 烤进数据的，运行时给不了，所以分组只能放在比较器外层：先比组号、再比排序键。
/// 好处是排序键和分组互不影响 —— 开关切换不用清缓存，也不用重算键。
int scriptBucket(String name) => _isCjk(_firstCode(name)) ? 1 : 0;

/// 第一个「字母或数字」的码点，跳过空格、标点和符号。
///
/// 用 `\p{L}\p{N}` 而不是手写标点范围：`【合集】照片`、`[照片] 01` 都该按括号里
/// 第一个真正的字分组，而全角字母 `Ａ` 仍然算字母。纯符号名返回 0（归非 CJK）。
int _firstCode(String name) {
  final RegExpMatch? match = _word.firstMatch(name);
  return match == null ? 0 : _codePointAt(name, match.start);
}

final RegExp _word = RegExp(r'[\p{L}\p{N}]', unicode: true);

/// `String.codePointAt` 不存在，非 BMP 字符（CJK 扩展 B 以后）要自己拼。
int _codePointAt(String text, int index) {
  final int high = text.codeUnitAt(index);
  if (high >= 0xD800 && high <= 0xDBFF && index + 1 < text.length) {
    final int low = text.codeUnitAt(index + 1);
    if (low >= 0xDC00 && low <= 0xDFFF) {
      return 0x10000 + ((high - 0xD800) << 10) + (low - 0xDC00);
    }
  }
  return high;
}

bool _isCjk(int code) =>
    (code >= 0x1100 && code <= 0x11FF) || // 谚文字母
    (code >= 0x3005 && code <= 0x3007) || // 々 〆 〇
    (code >= 0x3040 && code <= 0x30FF) || // 平假名 / 片假名
    (code >= 0x3130 && code <= 0x318F) || // 谚文兼容字母
    (code >= 0x3400 && code <= 0x4DBF) || // 汉字扩展 A
    (code >= 0x4E00 && code <= 0x9FFF) || // 汉字基本区
    (code >= 0xA960 && code <= 0xA97F) || // 谚文字母扩展 A
    (code >= 0xAC00 && code <= 0xD7FF) || // 谚文音节
    (code >= 0xF900 && code <= 0xFAFF) || // 汉字兼容
    (code >= 0xFF66 && code <= 0xFF9D) || // 半角片假名
    (code >= 0x31F0 && code <= 0x31FF) || // 片假名语音扩展
    (code >= 0x20000 && code <= 0x3FFFF); // 汉字扩展 B 及以后
