import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'elapsed.g.dart';

/// 表的主人凭据：谁 [Elapsed.start] 谁拿到，只有它能停这张表。
typedef ElapsedToken = Object;

/// 底部「用时」的唯一来源。
///
/// 扫描、重命名、撤销都是能跑上几秒到几分钟的长任务，谁开始谁重置，
/// 跑完定格。之前这个值存在扫描状态里，重命名结束后底部还停在扫描用的
/// 那几秒 —— 用户看到的时间和他刚才等的时间对不上。
///
/// keepAlive：计时器要跨页面存活，重命名在弹窗关掉之后才跑完。
@Riverpod(keepAlive: true)
class Elapsed extends _$Elapsed {
  DateTime? _startedAt;
  Timer? _ticker;
  ElapsedToken? _owner;

  @override
  Duration build() {
    ref.onDispose(() {
      _ticker?.cancel();
      _ticker = null;
      _startedAt = null;
      _owner = null;
    });
    return Duration.zero;
  }

  /// 开始计时，返回这次的凭据。
  ///
  /// 后开始的顶掉先开始的：边扫描边改名时，底部该显示正在进行的那件事。
  /// 停表认凭据，见 [stop]。
  ElapsedToken start() {
    final ElapsedToken token = ElapsedToken();
    _owner = token;
    _startedAt = DateTime.now();
    state = Duration.zero;
    // 100ms 刷一次：单个大文件搬运 / 解析期间没有其它事件，
    // 光靠任务本身发进度的话底部会停着不动。
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 100), _tick);
    return token;
  }

  /// 停表并定格在最终值。
  ///
  /// 只认最后一次 [start] 的凭据：扫描和重命名可能同时在跑（边扫边改名），
  /// 不加这道检查的话，先结束的那个会把还在跑的那个的计时停掉。
  /// 没在计时、或者凭据过期时什么也不做，保留当前值。
  void stop(ElapsedToken token) {
    if (!identical(token, _owner)) return;
    _owner = null;
    _ticker?.cancel();
    _ticker = null;
    final DateTime? started = _startedAt;
    _startedAt = null;
    if (started == null) return;
    state = DateTime.now().difference(started);
  }

  void _tick(Timer _) {
    final DateTime? started = _startedAt;
    if (started == null) return;
    state = DateTime.now().difference(started);
  }
}
