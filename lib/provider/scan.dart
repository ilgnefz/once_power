import 'dart:async';

import 'package:once_power/core/file.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/src/rust/api/file.dart' as rust;
import 'package:once_power/src/rust/api/model.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'scan.g.dart';

/// 扫描任务的进度快照。文件本身不进这里 —— 直接追加到 [fileListProvider]，
/// 列表只维护一份，避免两处状态互相同步。
class ScanState {
  const ScanState({
    this.added = 0,
    this.total = 0,
    this.done = 0,
    this.elapsed = Duration.zero,
    this.running = false,
    this.error,
  });

  /// 用户这次添加的条目数：文件夹只算 1 个。
  /// 拖入 1 个装了 6 张图的文件夹 → added 1、done 6；
  /// 文件夹本身作为一条处理（不展开）→ added 1、done 1。
  final int added;
  final int total;
  final int done;

  /// 从 [Scan.start] 起算的用时；任务结束后停在最终值，不清零。
  final Duration elapsed;
  final bool running;
  final String? error;

  /// 进度由「已收条数 / 本次传入条数」算出，Rust 不用额外发进度事件。
  /// total 为 0 时返回 null，交给进度条走 indeterminate。
  double? get progress => total == 0 ? null : done / total;

  /// 秒，两位小数，给底部「用时」用。
  String get elapsedText =>
      '${(elapsed.inMilliseconds / 1000).toStringAsFixed(2)}s';

  ScanState copyWith({
    int? added,
    int? total,
    int? done,
    Duration? elapsed,
    bool? running,
    String? error,
  }) => ScanState(
    added: added ?? this.added,
    total: total ?? this.total,
    done: done ?? this.done,
    elapsed: elapsed ?? this.elapsed,
    running: running ?? this.running,
    error: error ?? this.error,
  );
}

/// keepAlive：扫描是全局单任务，`ref.read` 创建的实例若被回收，
/// 正在跑的订阅会一起断掉。任务本身也由 Rust 侧的取消标志控制，不需要跟着页面销毁。
@Riverpod(keepAlive: true)
class Scan extends _$Scan {
  StreamSubscription<FileInfo>? _sub;
  final List<FileInfo> _buffer = <FileInfo>[];
  Timer? _flush;
  Timer? _ticker;
  DateTime? _startedAt;

  @override
  ScanState build() {
    ref.onDispose(() {
      _flush?.cancel();
      _ticker?.cancel();
      rust.cancelScan();
      unawaited(_sub?.cancel());
    });
    return const ScanState();
  }

  /// [added] 是用户添加的条目数（文件夹算 1 个），只用于底部展示；
  /// [paths] 是展开、过滤后真正要扫描的路径。
  void start(List<String> paths, {required int added}) {
    if (state.running || paths.isEmpty) return;

    _buffer.clear();
    _flush?.cancel();
    _flush = null;
    _startedAt = DateTime.now();
    state = ScanState(running: true, added: added, total: paths.length);

    // 每 100ms 刷一次用时：单个大文件解析期间没有新条目，光靠 _emit 计时会停住。
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 100), _tick);

    _sub = scanFiles(paths).listen(
      (FileInfo info) {
        // 顺序由 Rust 保证（批内 collect 保序 + 单线程逐条 add），这里只 append。
        _buffer.add(info);
        // 数据到达 ≠ 刷新：16ms 合帧，几十万条也不会打爆 rebuild。
        _flush ??= Timer(const Duration(milliseconds: 16), _emit);
      },
      onError: (Object error) {
        _flush?.cancel();
        _emit();
        _finish();
        state = state.copyWith(error: error.toString());
      },
      onDone: () {
        _flush?.cancel();
        _emit();
        _finish();
      },
    );
  }

  /// 取消按钮：Rust 看到标志就停发，本地立即断开，已收到的条目保留。
  ///
  /// [discard] 为 true 时连缓冲里还没刷进列表的条目一起丢掉 ——
  /// 清空列表 / 重新拖入前用它，避免上一批的残留混进新列表。
  Future<void> stop({bool discard = false}) async {
    rust.cancelScan();
    await _sub?.cancel();
    _sub = null;
    _flush?.cancel();
    _flush = null;
    if (discard) {
      _buffer.clear();
    } else {
      _emit();
    }
    _finish();
  }

  void _tick(Timer _) {
    final DateTime? started = _startedAt;
    if (started == null) return;
    state = state.copyWith(elapsed: DateTime.now().difference(started));
  }

  /// 收尾：停表并定格用时，之后不再变。
  void _finish() {
    _ticker?.cancel();
    _ticker = null;
    final DateTime? started = _startedAt;
    _startedAt = null;
    state = state.copyWith(
      running: false,
      elapsed: started == null
          ? state.elapsed
          : DateTime.now().difference(started),
    );
  }

  void _emit() {
    // 定时器触发后必须清掉，否则 `_flush ??=` 永远看到非 null，
    // 第一批之后的条目要等到 onDone 才会出现。
    _flush = null;
    if (_buffer.isEmpty) return;
    ref.read(fileListProvider.notifier).addAll(List<FileInfo>.of(_buffer));
    state = state.copyWith(done: state.done + _buffer.length);
    _buffer.clear();
  }
}
