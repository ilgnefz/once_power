import 'dart:async';

import 'package:flutter_notification/flutter_notification.dart'
    show NotificationHandle;
import 'package:once_power/core/file.dart';
import 'package:once_power/core/notification.dart';
import 'package:once_power/core/select.dart';
import 'package:once_power/core/thumbnail.dart';
import 'package:once_power/constant/key.dart';
import 'package:once_power/enmu/app.dart';
import 'package:once_power/provider/elapsed.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/provider/switch.dart';
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/service/storage.dart';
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
    this.running = false,
    this.error,
  });

  /// 用户这次添加的条目数：文件夹只算 1 个。
  /// 拖入 1 个装了 6 张图的文件夹 → added 1、done 6；
  /// 文件夹本身作为一条处理（不展开）→ added 1、done 1。
  final int added;
  final int total;
  final int done;
  final bool running;
  final String? error;

  ScanState copyWith({
    int? added,
    int? total,
    int? done,
    bool? running,
    String? error,
  }) => ScanState(
    added: added ?? this.added,
    total: total ?? this.total,
    done: done ?? this.done,
    running: running ?? this.running,
    error: error ?? this.error,
  );
}

/// 一次 Rust 调用：这一批路径 + 这一批的批大小。
class _Phase(final List<String> paths, final int chunk);

/// keepAlive：扫描是全局单任务，`ref.read` 创建的实例若被回收，
/// 正在跑的订阅会一起断掉。任务本身也由 Rust 侧的取消标志控制，不需要跟着页面销毁。
@Riverpod(keepAlive: true)
class Scan extends _$Scan {
  StreamSubscription<FileInfo>? _sub;
  final List<FileInfo> _buffer = <FileInfo>[];
  Timer? _flush;
  ElapsedToken? _timer;

  /// 进行中那张卡片；读取是边读边追加的（列表里没有别的进度可看），
  /// 进度和取消都挂在它身上。
  NotificationHandle? _notice;
  DateTime _noticeAt = DateTime.fromMillisecondsSinceEpoch(0);

  /// 还没跑的批次。拆成「前几条一批一个 + 剩下的大批」两段。
  final List<_Phase> _phases = <_Phase>[];
  bool _cancelled = false;

  /// 收尾卡片上追加的一行说明：日志恢复时用来报「跳过 N 个」。
  ///
  /// 恢复完也要把文件读进列表，如果恢复自己再弹一张卡片，屏幕上就会先闪
  /// 「恢复完成」再弹「读取中 / 读取完成」。合并成一张：读取卡片收尾时带上这行。
  String? _note;

  /// 新文件插在列表前面时，下一批该插到第几条之前。
  /// 只在 [start] 时读一次开关：扫描途中改设置不影响这一批，免得前后两段
  /// 分别插到两头，顺序乱掉。
  int _insertAt = 0;

  @override
  ScanState build() {
    ref.onDispose(() {
      _flush?.cancel();
      rust.cancelScan();
      unawaited(_sub?.cancel());
    });
    return const ScanState();
  }

  /// [added] 是用户添加的条目数（文件夹算 1 个），只用于底部展示；
  /// [paths] 是展开、过滤后真正要扫描的路径；[note] 见 [_note]。
  void start(List<String> paths, {required int added, String? note}) {
    if (state.running || paths.isEmpty) return;

    // 新一批读取开始：上一批可能还在后台生成封面，先让它停下。
    cancelThumbnails();
    _buffer.clear();
    _flush?.cancel();
    _flush = null;
    _cancelled = false;
    _note = note;
    _insertAt = StorageService.getBoolDefault(AppKeys.addFirst) ? 0 : -1;
    state = ScanState(running: true, added: added, total: paths.length);
    // 用时交给 elapsedProvider：重命名也用同一个表，底部只有一个「用时」。
    // 凭据留给 _finish —— 边扫描边改名时，这里不能把重命名的表停掉。
    _timer = ref.read(elapsedProvider.notifier).start();
    _notice = showScanNotification(total: paths.length, onCancel: stop);
    _noticeAt = DateTime.fromMillisecondsSinceEpoch(0);
    _phases
      ..clear()
      ..addAll(_split(paths));
    _pump();
  }

  /// 前 [scanFineCount] 条一批一个：列表里能一条一条冒出来，拖进来立刻看到
  /// 东西。第 50 条之后早滚出可视区了，再细也没人看，按 [scanChunkSize] 换吞吐。
  ///
  /// 拆成两次 Rust 调用而不是改 Rust 侧的分批逻辑：那边一次调用只认一个批大小，
  /// 而 `paths.chunks()` 是顺序跑的，两段在时间上也是顺序的，结果顺序不变。
  List<_Phase> _split(List<String> paths) {
    if (paths.length <= scanFineCount) return <_Phase>[_Phase(paths, 1)];
    return <_Phase>[
      _Phase(paths.sublist(0, scanFineCount), 1),
      _Phase(paths.sublist(scanFineCount), scanChunkSize),
    ];
  }

  /// 起下一批。第一批走完（或中间某批出错 / 取消）就不再往下走。
  void _pump() {
    if (_cancelled || _phases.isEmpty) return;
    final _Phase phase = _phases.removeAt(0);
    _sub = scanFiles(phase.paths, chunkSize: phase.chunk).listen(
      (FileInfo info) {
        // 顺序由 Rust 保证（批内 collect 保序 + 单线程逐条 add），这里只 append。
        _buffer.add(info);
        // 数据到达 ≠ 刷新：16ms 合帧，几十万条也不会打爆 rebuild。
        _flush ??= Timer(const Duration(milliseconds: 16), _emit);
      },
      onError: (Object error) {
        _flush?.cancel();
        _flush = null;
        _emit();
        _finish(error: error.toString());
      },
      onDone: () {
        _flush?.cancel();
        _flush = null;
        _emit();
        if (_cancelled) {
          _finish(cancelled: true);
        } else if (_phases.isEmpty) {
          _finish();
        } else {
          // 前 50 条收完，接着跑剩下那一大批。
          _pump();
        }
      },
    );
  }

  /// 取消按钮：Rust 看到标志就停发，本地立即断开，已收到的条目保留。
  ///
  /// [discard] 为 true 时连缓冲里还没刷进列表的条目一起丢掉 ——
  /// 清空列表 / 重新拖入前用它，避免上一批的残留混进新列表。
  /// [quiet] 为 true 时不弹「已取消读取」：这次停下是被新一批顶掉的，
  /// 用户没打算取消，紧接着还会有新的进度卡。
  Future<void> stop({bool discard = false, bool quiet = false}) async {
    _cancelled = true;
    _phases.clear();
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
    _finish(cancelled: true, quiet: quiet);
  }

  /// 收尾：停表并定格用时，之后不再变。
  void _finish({String? error, bool cancelled = false, bool quiet = false}) {
    final ElapsedToken? token = _timer;
    _timer = null;
    if (token != null) ref.read(elapsedProvider.notifier).stop(token);
    state = state.copyWith(running: false, error: error);
    _phases.clear();

    // 新一轮收尾：先让上一批封面生成停下，正常读完才给新文件生成。
    cancelThumbnails();
    if (error == null && !cancelled && state.done > 0) {
      // 读取期间用户可能正开着网格视图：收尾补一次过滤（对齐旧版
      // core/file.dart 的收尾处理），先滤掉 grid 显示不了的文件再生成封面，
      // 免得给马上要被移除的视频白解码一遍。
      // 影视模式只留视频，比 grid 的「图片 + 视频」更严，两个都开着时按影视算。
      final bool tvMode = ref.read(isTVModeProvider);
      final bool gridMode =
          ref.read(isViewModeProvider) &&
          !ref.read(currentModeProvider).isOrganize;
      if (tvMode) {
        filterFilesForTV(ref.container);
      } else if (gridMode) {
        filterFilesForGrid(ref.container);
      }
      // 只有看得见封面的视图才生成：列表模式不解封面，几百个视频白占 5 路
      // 解码器。之后再切进网格 / 影视时由 ViewButton / TvButton 补一次。
      if (tvMode || gridMode) requestThumbnails(ref.container);
    }

    final NotificationHandle? notice = _notice;
    _notice = null;
    final String? note = _note;
    _note = null;
    if (notice == null) return;
    if (quiet) {
      // 新一批马上要顶上来，这张卡连「已取消」都不用留。
      notice.close();
      return;
    }
    finishScanNotification(
      notice,
      done: state.done,
      error: error,
      cancelled: cancelled,
      note: note,
    );
  }

  void _emit() {
    // 定时器触发后必须清掉，否则 `_flush ??=` 永远看到非 null，
    // 第一批之后的条目要等到 onDone 才会出现。
    _flush = null;
    if (_buffer.isEmpty) return;
    final List<FileInfo> batch = List<FileInfo>.of(_buffer);
    final FileList notifier = ref.read(fileListProvider.notifier);
    if (_insertAt < 0) {
      notifier.addAll(batch);
    } else {
      notifier.insertAt(_insertAt, batch);
      // 下一批接在这一批后面，整批新文件才不会倒序。
      _insertAt += batch.length;
    }
    state = state.copyWith(done: state.done + _buffer.length);
    _buffer.clear();
    _syncNotice();
  }

  /// 卡片跟着列表涨，但不必 60fps：100ms 一次就够看出它在动，
  /// 每次 update 都会让卡片重新测量布局。
  void _syncNotice() {
    final NotificationHandle? notice = _notice;
    if (notice == null) return;
    final DateTime now = DateTime.now();
    if (now.difference(_noticeAt) < const Duration(milliseconds: 100)) return;
    _noticeAt = now;
    updateScanProgress(notice, done: state.done, total: state.total);
  }
}
