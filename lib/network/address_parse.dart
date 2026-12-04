import 'dart:convert';

import 'package:once_power/enmu/map.dart';
import 'package:once_power/network/address.dart';

/// 按服务商选解析。
///
/// 各家的成功标志（`status == '1'` / `status == 0` / `status == 'OK'` /
/// `status.code == 200` / 有没有 `error`）和地址字段名完全不同，分开写比塞进
/// 一个 if-else 好读。新增一家在 [MapService] 加一项，这里会因 switch 不穷尽
/// 而编译报错。
AddressResult parseAddress(MapService service, String body) {
  switch (service) {
    case MapService.amap:
      return _parseAmap(body);
    case MapService.tencent:
      return _parseTencent(body);
    case MapService.google:
      return _parseGoogle(body);
    case MapService.openCage:
      return _parseOpenCage(body);
    case MapService.geoapify:
      return _parseGeoapify(body);
    case MapService.nominatim:
      return _parseNominatim(body);
  }
}

/// 非 2xx 时正文里那句话：`Invalid apiKey`、`REQUEST_DENIED`…
///
/// 比只给一个状态码有用，设置页的「验证」会把它原样显示给用户。
String httpErrorMessage(String body) {
  final Object? data = _decode(body);
  if (data is! Map) return '';
  for (final String field in ['message', 'error_message', 'error', 'info']) {
    final String? text = _text(data[field]);
    if (text != null) return text;
  }
  // OpenCage 把说明放在 status.message 里。
  final Object? status = data['status'];
  if (status is Map) {
    final String? text = _text(status['message']);
    if (text != null) return text;
  }
  return '';
}

/// 解析高德的返回。
///
/// 没有查到地址时 `formatted_address` 是空数组而不是字符串（和
/// `province` 一样），不能直接当 String 用。
AddressResult _parseAmap(String body) {
  final Object? data = _decode(body);
  if (data is! Map<String, dynamic>) {
    return const AddressResult.fail('BAD_RESPONSE');
  }
  final Object? status = data['status'];
  if (status != '1' && status != 1) {
    return AddressResult.fail(_text(data['info']) ?? 'ERROR');
  }
  final Object? regeocode = data['regeocode'];
  final String? address = regeocode is Map
      ? _text(regeocode['formatted_address'])
      : null;
  if (address == null) return const AddressResult.fail('NO_ADDRESS');
  return AddressResult.ok(address);
}

/// 解析腾讯的返回。
///
/// `status` 是数字（0 正常），错误说明在 `message` 里（`key格式错误` 之类）。
/// 地址优先用 `result.address`（完整到门牌），没有再退 `formatted_addresses`
/// 的 recommend / rough —— 偏远地区这两项可能是空串。
AddressResult _parseTencent(String body) {
  final Object? data = _decode(body);
  if (data is! Map<String, dynamic>) {
    return const AddressResult.fail('BAD_RESPONSE');
  }
  final Object? status = data['status'];
  if (!(status == 0 || status == '0')) {
    return AddressResult.fail(_text(data['message']) ?? '${status ?? 'ERROR'}');
  }
  final Object? result = data['result'];
  if (result is! Map) return const AddressResult.fail('BAD_RESPONSE');
  final Object? formatted = result['formatted_addresses'];
  final String? address =
      _text(result['address']) ??
      (formatted is Map ? _text(formatted['recommend']) : null) ??
      (formatted is Map ? _text(formatted['rough']) : null);
  if (address == null) return const AddressResult.fail('NO_ADDRESS');
  return AddressResult.ok(address);
}

/// 解析谷歌。`status` 是字符串，成功是 `OK`，地址在 `results[0]`。
AddressResult _parseGoogle(String body) {
  final Object? data = _decode(body);
  if (data is! Map<String, dynamic>) {
    return const AddressResult.fail('BAD_RESPONSE');
  }
  final Object? status = data['status'];
  if (status != 'OK') {
    return AddressResult.fail(
      _text(data['error_message']) ?? _text(status) ?? 'ERROR',
    );
  }
  final String? address = _firstField(data['results'], 'formatted_address');
  if (address == null) return const AddressResult.fail('NO_ADDRESS');
  return AddressResult.ok(address);
}

/// 解析 OpenCage。状态在 `status.code`（200 正常），地址在 `results[0].formatted`。
AddressResult _parseOpenCage(String body) {
  final Object? data = _decode(body);
  if (data is! Map<String, dynamic>) {
    return const AddressResult.fail('BAD_RESPONSE');
  }
  final Object? status = data['status'];
  final Object? code = status is Map ? status['code'] : null;
  if (code is num && code != 200) {
    final String? message = status is Map ? _text(status['message']) : null;
    return AddressResult.fail(message ?? 'HTTP ${code.toInt()}');
  }
  final String? address = _firstField(data['results'], 'formatted');
  if (address == null) return const AddressResult.fail('NO_ADDRESS');
  return AddressResult.ok(address);
}

/// 解析 Geoapify。返回的是 GeoJSON，地址在 `features[0].properties.formatted`；
/// 没查到是空数组，Key 有问题时正文里是 `message`。
AddressResult _parseGeoapify(String body) {
  final Object? data = _decode(body);
  if (data is! Map<String, dynamic>) {
    return const AddressResult.fail('BAD_RESPONSE');
  }
  final String? address = _firstField(data['features'], 'formatted');
  if (address != null) return AddressResult.ok(address);
  return AddressResult.fail(
    _text(data['message']) ?? _text(data['error']) ?? 'NO_ADDRESS',
  );
}

/// 解析 Nominatim。地址就是 `display_name`，没查到是 `{"error":"Unable to geocode"}`。
AddressResult _parseNominatim(String body) {
  final Object? data = _decode(body);
  if (data is! Map<String, dynamic>) {
    return const AddressResult.fail('BAD_RESPONSE');
  }
  final String? error = _text(data['error']);
  if (error != null) return AddressResult.fail(error);
  final String? address = _text(data['display_name']);
  if (address == null) return const AddressResult.fail('NO_ADDRESS');
  return AddressResult.ok(address);
}

/// 取数组第一项里的一个字符串字段。
///
/// 谷歌 / OpenCage 的成功结果都是「数组里第一项」，Geoapify 是 GeoJSON 的
/// `properties`，字段名不同但形状一样，共用这一小段。
String? _firstField(Object? list, String field) {
  if (list is! List || list.isEmpty) return null;
  final Object? first = list.first;
  if (first is! Map) return null;
  // Geoapify 的地址在 properties 里，其他两家直接在对象上。
  final Object? nested = first['properties'];
  return _text(first[field]) ?? (nested is Map ? _text(nested[field]) : null);
}

Object? _decode(String body) {
  try {
    return jsonDecode(body);
  } catch (_) {
    return null;
  }
}

/// 接口里「没有」的统一写法是空字符串或空数组，都当没取到。
String? _text(Object? value) {
  if (value is! String) return null;
  final String text = value.trim();
  return text.isEmpty ? null : text;
}
