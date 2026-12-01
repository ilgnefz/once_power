import 'dart:math';

import 'package:once_power/enmu/add.dart';
import 'package:once_power/enmu/date.dart';
import 'package:once_power/model/advance.dart';
import 'package:once_power/src/rust/api/model.dart';

import '../address.dart';
import 'advance.dart';
import 'normal.dart';

/// 添加模式：先生成要插入的内容，再按位置插进名字（或后缀）。
(String, String) advanceAddName(
  AdvanceMenuAdd menu,
  FileInfo file,
  int index,
  String name,
  String ext,
) {
  final String value = switch (menu.mode) {
    AddMode.enter => menu.value,
    AddMode.indexes => _formatNum(
      menu.index.start + index * menu.index.step,
      menu.index.width,
    ),
    AddMode.random => _randomValue(menu.randomValue, menu.randomLength),
    AddMode.folder => _folderName(file.folder),
    AddMode.width => file.visual?.width.toString() ?? '',
    AddMode.height => file.visual?.height.toString() ?? '',
    AddMode.extension => file.ext,
    AddMode.group => file.group == advanceAllGroup ? '' : file.group,
    AddMode.date => _dateValue(menu.date, file),
    AddMode.meta => _metaValue(menu.meta, file.meta),
  };
  return insertPosition(menu, name, value, ext);
}

/// 序号补零。位数 0 表示「不要数字」，比位数短时左补 0，长了不截断。
String _formatNum(int number, int width) {
  if (width <= 0) return '';
  return number.toString().padLeft(width, '0');
}

const Map<String, String> _randomRanges = <String, String>{
  'a-z': 'abcdefghijklmnopqrstuvwxyz',
  'A-Z': 'ABCDEFGHIJKLMNOPQRSTUVWXYZ',
  '0-9': '0123456789',
};

final Random _random = Random();

/// 从勾选的字符集里随机取 [length] 个字符。
///
/// 字符集先展开再合并去重（`a-z` 和自定义的 `abc` 同时勾选不会让 a/b/c
/// 出现概率翻倍）。
String _randomValue(List<String> sources, int length) {
  if (length <= 0) return '';
  final Set<String> pool = <String>{
    for (final String source in sources) ..._expand(source),
  };
  if (pool.isEmpty) return '';
  final String chars = pool.join();
  final StringBuffer buffer = StringBuffer();
  for (int i = 0; i < length; i++) {
    buffer.write(chars[_random.nextInt(chars.length)]);
  }
  return buffer.toString();
}

List<String> _expand(String source) {
  final String? range = _randomRanges[source];
  final String text = range ?? source;
  return <String>[for (final int rune in text.runes) String.fromCharCode(rune)];
}

/// 路径的最后一段。Windows 的反斜杠和正斜杠都要认。
String _folderName(String folder) {
  final int index = folder.lastIndexOf(RegExp(r'[\\/]'));
  return index < 0 ? folder : folder.substring(index + 1);
}

/// 日期片段：日期 / 星期 / 时间按勾选拼起来，分隔符可自定义。
String _dateValue(AdvanceDate config, FileInfo file) {
  final DateTime? date = dateOf(config.type, file);
  if (date == null) return '';
  // 14 位定长，年月日时分秒各占固定位置。
  final String compact = compactDateTime(date);
  final List<String> parts = <String>[
    if (config.dateStyle != DateStyle.hidden)
      _showDate(compact, config.dateStyle),
    if (config.weekdayStyle != WeekdayStyle.hidden)
      weekdayNames[date.weekday - 1][config.weekdayStyle.value],
    if (config.timeStyle != TimeStyle.hidden)
      _showTime(compact, config.timeStyle),
  ];
  final String separator = config.dateSeparate.isCustom
      ? config.separate
      : config.dateSeparate.value;
  return parts.where((String part) => part.isNotEmpty).join(separator);
}

String _showDate(String compact, DateStyle style) {
  if (compact.length < 8) return '';
  final String year = compact.substring(0, 4);
  final String month = compact.substring(4, 6);
  final String day = compact.substring(6, 8);
  return switch (style) {
    DateStyle.hidden => '',
    DateStyle.none => '$year$month$day',
    DateStyle.chinese => '$year年$month月$day日',
    DateStyle.year => '$year年',
    DateStyle.month => '$month月',
    DateStyle.day => '$day日',
    DateStyle.space => '$year $month $day',
    DateStyle.dash => '$year-$month-$day',
    DateStyle.dot => '$year.$month.$day',
    DateStyle.underscore => '${year}_${month}_$day',
  };
}

String _showTime(String compact, TimeStyle style) {
  if (compact.length < 14) return '';
  final String hour = compact.substring(8, 10);
  final String minute = compact.substring(10, 12);
  final String second = compact.substring(12, 14);
  return switch (style) {
    TimeStyle.hidden => '',
    TimeStyle.none => '$hour$minute$second',
    TimeStyle.chinese => '$hour时$minute分$second秒',
    TimeStyle.english => '${hour}h${minute}m${second}s',
    TimeStyle.space => '$hour $minute $second',
    TimeStyle.dash => '$hour-$minute-$second',
    TimeStyle.dot => '$hour.$minute.$second',
    TimeStyle.underscore => '${hour}_${minute}_$second',
  };
}

/// 元数据取值。标题/歌手/专辑/年份只有音频标签里有，
/// 厂商/机型来自图片和视频的 EXIF，位置优先用查好的中文地址。
///
/// 取不到就返回空串：这时整段（含前后缀）都不插入，免得名字里多出 `()`。
String _metaValue(AdvanceMetaData config, MetaInfo? meta) {
  final String value = switch (config.type) {
    MetaDataType.title => meta is MetaInfo_Audio ? meta.audio.title : '',
    MetaDataType.artist => meta is MetaInfo_Audio ? meta.audio.artist : '',
    MetaDataType.album => meta is MetaInfo_Audio ? meta.audio.album : '',
    MetaDataType.year => meta is MetaInfo_Audio ? meta.audio.year : '',
    MetaDataType.make => switch (meta) {
      MetaInfo_Photo() => meta.photo.make ?? '',
      MetaInfo_Video() => meta.video.make ?? '',
      _ => '',
    },
    MetaDataType.model => switch (meta) {
      MetaInfo_Photo() => meta.photo.model ?? '',
      MetaInfo_Video() => meta.video.model ?? '',
      _ => '',
    },
    // 地址是异步查回来的（见 provider/address.dart），这里同步读缓存；
    // 还没查到时先用经纬度占位，那一批查完会自动重算一遍名字。
    MetaDataType.location => switch (meta) {
      MetaInfo_Photo() =>
        meta.photo.latitude == null || meta.photo.longitude == null
            ? ''
            : cachedAddress(meta.photo) ??
                  '${meta.photo.latitude}, ${meta.photo.longitude}',
      _ => '',
    },
  };
  if (value.isEmpty) return '';
  return '${config.prefix}$value${config.suffix}';
}

/// 把 [value] 插进名字。
///
/// 按 [AddPosition.front] / [AddPosition.behind] 时 [AdvanceMenuAdd.positionIndex]
/// 是「从这一端起第几个字符之后」，超出长度就贴边；[AddPosition.end] 插在后缀
/// 后面（旧版行为，等于名字的最末尾）；[AddPosition.interval] 每 N 个字符插一次。
///
/// 字符按 rune 切，避免把 emoji 的代理对拆成两半。
(String, String) insertPosition(
  AdvanceMenuAdd menu,
  String name,
  String value,
  String ext,
) {
  final int position = menu.positionIndex;
  switch (menu.position) {
    case AddPosition.front:
      final List<String> chars = advanceChars(name);
      chars.insert((position - 1).clamp(0, chars.length), value);
      return (chars.join(), ext);
    case AddPosition.behind:
      final List<String> chars = advanceChars(name).reversed.toList();
      chars.insert((position - 1).clamp(0, chars.length), value);
      return (chars.reversed.join(), ext);
    case AddPosition.end:
      return (name, '$ext$value');
    case AddPosition.interval:
      if (position <= 0 || name.isEmpty) return (name, ext);
      final List<String> chars = advanceChars(name);
      final List<String> chunks = <String>[];
      for (int i = 0; i < chars.length; i += position) {
        final int end = i + position < chars.length
            ? i + position
            : chars.length;
        chunks.add(chars.sublist(i, end).join());
      }
      return (chunks.join(value), ext);
  }
}
