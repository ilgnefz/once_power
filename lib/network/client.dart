import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';

/// 一次 GET 的结果：成功时给正文和状态码，失败时只给一句原因。
///
/// 不按 2xx 抛异常：TMDB / OMDb / 地图这几家都把「Key 不对」「没这款片」
/// 放在 HTTP 200 的正文里，状态码得交回各家的解析自己判断。所以非 2xx 也
/// 走 `body` + `status`，只有连不上 / 超时才落到 `error`（值为 `TIMEOUT`
/// 或异常文本）。
typedef NetResponse = ({String body, int? status, String? error});

/// 发给某一家接口的一次 GET。
///
/// 每次请求新建一个 Dio、用完就关：这几个接口都是「点一下查一次」，留着
/// 连接池没有收益，反而让超时和取消的语义变复杂。
///
/// [headers] 只放这一家特有的（Bearer、User-Agent）；`Accept` 是共同默认值。
Future<NetResponse> getText(
  Uri uri, {
  Map<String, dynamic>? headers,
  Duration connectTimeout = const Duration(seconds: 5),
  required Duration receiveTimeout,
}) async {
  final Dio dio = Dio(
    BaseOptions(
      connectTimeout: connectTimeout,
      receiveTimeout: receiveTimeout,
      headers: <String, dynamic>{
        HttpHeaders.acceptHeader: 'application/json',
        ...?headers,
      },
      // 自己按状态码取正文里的错误说明，不让 dio 提前把非 2xx 抛成异常。
      validateStatus: (int? status) => status != null,
      // 拿原始字符串，交给各家的 jsonDecode：不同 content-type 下 dio 会给出
      // Map 或 String 两种 data，统一成字符串就不用两边都写一遍。
      responseType: ResponseType.plain,
    ),
  );
  try {
    final Response<dynamic> response = await dio.getUri<dynamic>(uri);
    return (
      body: response.data?.toString() ?? '',
      status: response.statusCode,
      error: null,
    );
  } on DioException catch (error) {
    return (
      body: '',
      status: null,
      error: _isTimeout(error) ? 'TIMEOUT' : (error.message ?? '$error'),
    );
  } on TimeoutException {
    return (body: '', status: null, error: 'TIMEOUT');
  } catch (error) {
    return (body: '', status: null, error: '$error');
  } finally {
    dio.close();
  }
}

/// 连接 / 发送 / 接收任一段超时都算超时；UI 上只显示「超时」两个字。
bool _isTimeout(DioException error) =>
    error.type == DioExceptionType.connectionTimeout ||
    error.type == DioExceptionType.sendTimeout ||
    error.type == DioExceptionType.receiveTimeout ||
    error.error is TimeoutException;
