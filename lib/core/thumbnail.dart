import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fvp/fvp.dart';
import 'package:image/image.dart' as img;
import 'package:once_power/constant/key.dart';
import 'package:once_power/core/app_log.dart';
import 'package:once_power/model/file.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/provider/thumbnail.dart';
import 'package:once_power/service/storage.dart';
import 'package:once_power/src/rust/api/image.dart';
import 'package:once_power/src/rust/api/model.dart';

import 'video_session.dart';

import 'package:video_player/video_player.dart';

/// 封面统一压缩到的宽度（网格格宽的 2~3 倍，够清晰又省内存）。
const int _thumbnailWidth = 640;

/// 并行解码槽位数。
///
/// 单张封面的耗时几乎全在 `initialize` + 等第一帧，串行做就是「一批视频按
/// 每个 1 秒排队」。这里对齐旧项目（once_power_o）的 5：同样的单个耗时下，
/// 5 槽比 3 槽快 60% 以上，用户点开网格后就能看到封面一张张冒出来。
/// （mdk 在 Windows 上每个播放器会单独建一套 D3D11 设备，开太多会和驱动抢
/// 资源，5 是旧版长期跑下来的安全值，别再往上加。）
const int _concurrency = 5;

/// 单步（seek / snapshot）最长等待。原生调用卡死时不能让整个队列陪着等，
/// 超时就当这一张失败，写错误图继续下一个。
const Duration _stepTimeout = Duration(seconds: 5);

/// 槽位错峰启动的间隔，见 [_staggered]。
const Duration _slotStagger = Duration(milliseconds: 60);

/// 一轮队列里最多记多少条失败日志：坏文件多的时候别把诊断日志刷满。
const int _maxFailureLogs = 10;

/// 单张图片封面的最长等待。PSD 解码比视频抽帧慢，但也不能无限等。
const Duration _imageTimeout = Duration(seconds: 30);

/// 封面截取时间的上限（秒）。设置页的输入框也用这个上限。
const int maxThumbnailSecond = 3600;

/// 生成队列的代次。每次新扫描 +1，旧批次据此提前退出，不再往新列表里写。
int _generation = 0;

/// 队列是否正在跑。
///
/// 切进网格 / 影视视图时会请求一次生成（[requestThumbnails]）：正跑着的那批
/// 已经够用，再起一轮会把 `_generation` 顶掉、让手里的半成品全部白解。
bool _running = false;

/// 本轮已经记过几条失败日志，上限 [_maxFailureLogs]。
int _failureLogs = 0;

/// 上一批封面任务的收尾句柄。
///
/// `cancelThumbnails()` 只是把代次 +1，旧批次的播放器还要走完 dispose 才真正
/// 释放原生解码器。扫描收尾会立刻排新一轮，两批叠在一起就是同时建好几套
/// D3D11 设备，正是添加文件时闪退的高发点。新批次必须等旧批次**整批退出**
/// （含 finally 里的 dispose）再开始。
Future<void> _batchTail = Future<void>.value();

/// 这一批里有没有哪一张 snapshot 卡死了。
///
/// snapshot 超时说明原生渲染线程那边还挂着一次 draw call，此时再截下一张、
/// 或者把卡住的那只播放器拆掉，都会在已经不对的状态上继续读写：mdk 在
/// Debug 里会直接弹「abort() has been called」的 C++ 运行时对话框，窗口卡死。
/// 一旦踩到就放弃这一批余下的视频封面，比整进程崩掉划算。
bool _snapshotStalled = false;

/// 取消当前正在跑的封面生成（清空列表 / 重新读取时调用）。
void cancelThumbnails() {
  _generation++;
  _running = false;
}

/// 切到「看得见封面」的视图（网格 / 影视）时补一次生成。
///
/// 扫描收尾只在当时就在这两类视图里才生成封面 —— 列表模式不看封面，几百个
/// 视频白解一遍既费电又拖慢列表。用户之后切进来看时，由这里补上。
///
/// 不在调用点直接开跑：调用它的地方都在「刚整表重建完 / 刚弹完通知」的同步
/// 流程里，同一帧还要建 5 个解码器，那一帧必掉。排到这一帧画完之后再起，
/// 配合 [_staggered] 就能把尖峰从「通知弹出来那一下」挪到后面几帧。
void requestThumbnails(ProviderContainer container) {
  if (_running) return;
  unawaited(
    SchedulerBinding.instance.endOfFrame.then((_) async {
      // 这一帧里列表可能又被改过（读取收尾刚 filter 完），也可能已经有一轮
      // 在跑了 —— 让先到的那轮跑完，别互相顶掉半成品。
      if (_running) return;
      await generateThumbnails(container);
    }),
  );
}

/// 当前设置里「截取第几秒作封面」，默认 1 秒（对齐旧版写死的值）。
int thumbnailSecond() => (StorageService.getInt(AppKeys.thumbnailTime) ?? 1)
    .clamp(0, maxThumbnailSecond);

/// 后台给「Flutter 自己出不了封面」的文件生成缩略图。
///
/// 视频：fvp 逐个 initialize → 定位到设置的秒数 → 播一小会儿取一帧 →
/// snapshot 拿 RGBA → isolate 里转正 / 压到 640 宽 / 编码 JPG。
/// 图片：目前只有 psd，把路径丢给 Rust 的 `read_image_cover`，解码 / 缩放 /
/// 编码都在 Rust 线程池里做完。
/// 失败（初始化失败、无视频轨、截图为空、解码或编码失败）统一写空字节，
/// 让界面落到错误图。
///
/// avif 不在这个队列里：`flutter_avif` 的 `FileAvifImage` 能像普通图片一样
/// 直接渲染，不需要预生成封面。
///
/// 视频和图片分两条队列：视频 [_concurrency] 个槽并行，图片固定 1 个槽串行
/// （psd 单张能吃几百 MB，见下面的说明）。每步都检查 [generation] 是否还是
/// 自己那一批，被新一轮扫描顶掉就立刻停。
Future<void> generateThumbnails(ProviderContainer container) async {
  final Future<void> previous = _batchTail;
  final Completer<void> done = Completer<void>();
  _batchTail = done.future;
  // 先占住代次和 running，等上一批的旧槽位看到新代次主动退出；否则等待
  // 期间又来一次 requestThumbnails，会排出一遍完全重复的批次。
  final int generation = ++_generation;
  _running = true;
  _failureLogs = 0;
  _snapshotStalled = false;
  // 等上一批把播放器都释放掉，再建这一批的解码器。
  await previous;
  // 等待期间又被 cancel / 新扫描顶掉：这一批作废，由更新的那批接手。
  // 不动 _running —— 更新的那批已经把它占住了。
  if (generation != _generation) {
    if (!done.isCompleted) done.complete();
    return;
  }
  final List<FileInfo> pending = <FileInfo>[
    for (final FileInfo file in container.read(fileListProvider))
      if (file.needsCover &&
          (file.visual?.thumbnail == null || file.visual!.thumbnail!.isEmpty))
        file,
  ];
  // 换了一批文件之后，旧封面不该一直占着内存。
  container.read(videoThumbnailsProvider.notifier).retainOnly(<String>{
    for (final FileInfo file in container.read(fileListProvider)) file.id,
  });
  if (pending.isEmpty) {
    _running = false;
    if (!done.isCompleted) done.complete();
    return;
  }

  // 视频和图片封面分两条队列：
  //
  // - 视频抽帧是 native 解码 + 等一帧，5 路并行才能把「一张一队」的等待摊薄；
  // - 图片（psd）走 Rust 解合成图，单张能吃几百 MB，`read_image_cover` 的注释
  //   明确要求「不要并发调」。混在同一条队列里时 5 个槽可能同时解 5 张 PSD，
  //   内存一爆整机就卡，还会把视频的槽全占住。
  //
  // 所以图片固定 1 个槽串行跑，两条队列互不占用。
  final List<FileInfo> videos = <FileInfo>[
    for (final FileInfo file in pending)
      if (file.fileType == FileType.video) file,
  ];
  final List<FileInfo> covers = <FileInfo>[
    for (final FileInfo file in pending)
      if (file.fileType != FileType.video) file,
  ];

  int videoIndex = 0;
  Future<void> videoSlot() async {
    while (generation == _generation &&
        !_snapshotStalled &&
        videoIndex < videos.length) {
      final FileInfo file = videos[videoIndex++];
      if (generation != _generation) break;
      await _generateVideo(container, file, generation);
    }
  }

  int coverIndex = 0;
  Future<void> coverSlot() async {
    while (generation == _generation && coverIndex < covers.length) {
      final FileInfo file = covers[coverIndex++];
      if (generation != _generation) break;
      await _generateImage(container, file, generation);
    }
  }

  try {
    await Future.wait(<Future<void>>[
      if (videos.isNotEmpty)
        for (int i = 0; i < _concurrency.clamp(1, videos.length); i++)
          _staggered(i, videoSlot),
      if (covers.isNotEmpty) coverSlot(),
    ]);
  } finally {
    // 被新一轮顶掉时不要清标志：新的那轮已经把它置回 true 了。
    if (generation == _generation) _running = false;
    if (!done.isCompleted) done.complete();
  }
}

/// 第 [index] 个槽延后 `index × [_slotStagger]` 才上手。
///
/// 5 个槽同时开就是 5 次同步 FFI 打开文件、5 个 mdk 播放器同时建解码器，
/// 这一下正好压在「读取完成」那一帧上（列表刚整表重建完、通知还在动画），
/// 用户看到的就是通知弹出时掉帧。摊开 240ms 后第一个槽照旧立刻开始，总吞吐
/// 几乎不变，尖峰被磨平。
Future<void> _staggered(int index, Future<void> Function() slot) async {
  if (index > 0) await Future<void>.delayed(_slotStagger * index);
  await slot();
}

/// 记一条封面失败。异常以前是全吞的，闪退之后翻日志什么也看不到；
/// 这里带上阶段、路径和原因，下次再出问题能直接看出卡在哪一步。
void _logFailure(String kind, FileInfo file, Object error) {
  if (_failureLogs >= _maxFailureLogs) return;
  _failureLogs++;
  AppLog.warning('thumbnail($kind) ${file.path}: $error');
}

/// 改了封面截取时间后，让列表里已有的视频按新时间重出一遍封面。
///
/// 先把旧封面清成 null（空字节在界面上是错误图，不清掉会被当成「已有封面」
/// 跳过），再走正常的生成队列。
Future<void> regenerateThumbnails(ProviderContainer container) async {
  cancelThumbnails();
  container.read(fileListProvider.notifier).clearThumbnails();
  container.read(videoThumbnailsProvider.notifier).clear();
  await generateThumbnails(container);
}

/// 图片封面：交给 Rust 的 `read_image_cover`（目前只认 psd）。
///
/// 只把编好的 JPEG 字节带回来；超时按失败处理，避免一张坏图解不出来把
/// 队列卡死。
Future<void> _generateImage(
  ProviderContainer container,
  FileInfo file,
  int generation,
) async {
  Uint8List bytes;
  try {
    bytes = await readImageCover(path: file.path, maxWidth: _thumbnailWidth)
        .timeout(
          _imageTimeout,
          onTimeout: () {
            _logFailure('image', file, 'timeout');
            return Uint8List(0);
          },
        );
  } catch (error) {
    _logFailure('image', file, error);
    bytes = Uint8List(0);
  }
  _write(container, file.id, bytes, generation);
}

Future<void> _generateVideo(
  ProviderContainer container,
  FileInfo file,
  int generation,
) async {
  // 原生崩掉时进程是直接消失的，异常处理跑不到；这行 debug 是崩了之后
  // 唯一能看出「停在哪一个文件」的线索（诊断日志在崩溃时不会自删）。
  AppLog.debug('thumbnail(video) start ${file.path}');
  VideoPlayerController? controller;
  // snapshot 卡死时置位：这只播放器原生侧还有调用没回来，不能拆。
  bool abandoned = false;
  try {
    controller = VideoPlayerController.file(File(file.path));
    await controller.initialize().timeout(
      const Duration(seconds: 10),
      onTimeout: () => throw StateError('initialize timeout'),
    );
    AppLog.debug('thumbnail(video) initialized ${file.path}');
    trackVideoPlayer(playerIdOf(controller));
    if (generation != _generation) return;

    await controller.setVolume(0);
    // 先播起来再定位：在「刚初始化、还没开始解码」的播放器上 seek 最容易
    // 踩到 mdk 的原生问题，播放中定位才是预览拖动走过的那条路径。
    await controller.play();
    // 默认就截第 1 秒：直接播到那一帧最稳也最快，不用再 seek。
    // 旧项目写死「播 1 秒再截」，整条链路 1 秒出图；上一版无条件 seek +
    // 两次固定等待（150ms + 400ms）把单张拖到 1 秒以上，还多一次原生调用。
    final int second = thumbnailSecond();
    if (second <= 2) {
      await Future<void>.delayed(Duration(milliseconds: 500 + second * 180));
      if (generation != _generation) return;
    } else {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (generation != _generation) return;
      await _seekToCaptureTime(controller);
      // 定位之后要真解码出一帧才能 snapshot，稍等一小会儿再截。
      await Future<void>.delayed(const Duration(milliseconds: 180));
      if (generation != _generation) return;
    }
    await controller.pause();
    AppLog.debug('thumbnail(video) capture ${file.path}');

    final Uint8List encoded = await captureVideoFrame(controller);
    AppLog.debug('thumbnail(video) encoded ${file.path}');
    if (generation != _generation) return;
    _write(container, file.id, encoded, generation);
  } catch (error) {
    _logFailure('video', file, error);
    // snapshot 超时 = 原生侧还挂着一次没回来的 draw call。这一批余下的封面
    // 全部放弃（见 [_snapshotStalled]），卡住的这只播放器也不拆。
    if (error is StateError && error.message == 'snapshot failed') {
      _snapshotStalled = true;
      abandoned = true;
    }
    _write(container, file.id, Uint8List(0), generation);
  } finally {
    // 释放必须**等到真的释放完**再进下一个。以前这里只是 `dispose()` 不 await，
    // 原生侧的拆解还在跑，槽位已经去建下一个解码器了：几十上百个小视频连着
    // 处理，就是一路「边拆边建」，mdk 在 Windows 上每建一个播放器都要开一套
    // D3D11 资源，攒到一定程度直接崩进程（用户看到的就是闪退）。
    final VideoPlayerController? toDispose = controller;
    if (toDispose != null && !abandoned) {
      untrackVideoPlayer(playerIdOf(toDispose));
      try {
        // 加超时兜底：原生卡住时宁可漏放一个播放器，也不能让整个队列停住。
        await toDispose.dispose().timeout(const Duration(seconds: 5));
      } catch (_) {}
    }
    // abandoned 的播放器不 dispose 也不注销登记：它还在原生侧跑，拆它就是
    // 在已释放的资源上继续读写；留给下次启动的 releaseStaleVideoPlayers 收。
  }
}

/// snapshot 的全局闸门。
///
/// snapshot 是「让渲染线程重画一帧，再从 GPU 读回像素」，5 个槽同时进来就是
/// 5 次并发回读。集显上这会把 D3D11 设备压到复位 —— 表现正是窗口卡成无响应、
/// 或者进程直接消失。回读只占一张封面里很短的一段（大头是 initialize 和等
/// 第一帧），排队几乎不影响总吞吐，所以一次只放一个。
Future<void> _snapshotGate = Future<void>.value();

Future<T> _serialSnapshot<T>(Future<T> Function() action) {
  final Completer<T> result = Completer<T>();
  // 把 action 的错误收进 result，闸门本身必须正常走完：一处失败不能把后面
  // 所有封面卡在队列里。
  _snapshotGate = _snapshotGate.then((_) async {
    try {
      result.complete(await action());
    } catch (error, stack) {
      result.completeError(error, stack);
    }
  });
  return result.future;
}

/// 把播放器当前显示的帧截成封面字节（JPEG，宽度不超过 [_thumbnailWidth]）。
///
/// 后台抽帧和预览里的「截取当前帧」共用这一条路径：snapshot 拿像素，按视频的
/// rotation 转正再压缩。手机竖拍的 rotation 存在元数据里，不转的话封面是横的。
/// snapshot 依赖渲染线程回帧，卡住时用 [_stepTimeout] 兜底。
Future<Uint8List> captureVideoFrame(VideoPlayerController controller) async {
  final videoInfo = controller.getMediaInfo()?.video;
  if (videoInfo == null || videoInfo.isEmpty) {
    throw StateError('no video stream');
  }
  final stream = videoInfo.first;
  final int width = stream.codec.width;
  final int height = stream.codec.height;
  if (width <= 0 || height <= 0) throw StateError('invalid video size');

  // 和旧版一样用**无参数 snapshot()**：带 width/height 会让 mdk 在渲染线程
  // 里临时改渲染目标尺寸，它的 SDK changelog 里这类路径有一串 snapshot
  // 崩溃记录；缩到 640 的活全部交给下面的编码 isolate，不碰原生渲染尺寸。
  // 超时必须算在闸门**里面**：套在外面的话调用方早就走了，闸门还在等一个
  // 永远不回来的 draw call，后面所有封面跟着一起死。
  final Uint8List? snapshot = await _serialSnapshot(
    () => controller.snapshot().timeout(_stepTimeout, onTimeout: () => null),
  );
  if (snapshot == null || snapshot.isEmpty) {
    throw StateError('snapshot failed');
  }
  final int raw = width * height * 4;
  if (snapshot.length != raw) {
    throw StateError('unexpected snapshot size: ${snapshot.length}');
  }
  // 转正 + 缩放 + 编码交给常驻 isolate：这段是纯 CPU 活，压在主 isolate 上
  // 会和滚动、封面回填抢同一帧。超时按失败处理，不让一张图卡住整条队列。
  return _Encoder.encode(snapshot, width, height, stream.rotation).timeout(
    const Duration(seconds: 10),
    onTimeout: () => throw StateError('encode timeout'),
  );
}

/// 把播放位置挪到设置的那一秒。
///
/// 目标超出视频时长（设置值太大 / 短片）时退到最后一秒，短视频再兜底到 0。
/// seek 失败不算致命：留在起点截一帧，总比整个封面变成错误图好。
Future<void> _seekToCaptureTime(VideoPlayerController controller) async {
  final int second = thumbnailSecond();
  if (second <= 0) return;
  final Duration duration = controller.value.duration;
  Duration target = Duration(seconds: second);
  if (duration > Duration.zero && target >= duration) {
    target = duration - const Duration(seconds: 1);
    if (target < Duration.zero) target = Duration.zero;
  }
  try {
    await controller.seekTo(target).timeout(_stepTimeout);
  } catch (_) {}
}

void _write(
  ProviderContainer container,
  String id,
  Uint8List bytes,
  int generation,
) {
  if (generation != _generation) return;
  writeVideoCover(container, id, bytes);
}

/// 把封面写进文件字段和按 id 缓存的 provider。
///
/// 先落字段（不通知），再通知那一格：整表重建每出一张就来一次，几百个视频
/// 会把界面刷成幻灯片。预览里手动截帧也走这里。
void writeVideoCover(ProviderContainer container, String id, Uint8List bytes) {
  container.read(fileListProvider.notifier).updateThumbnail(id, bytes);
  container.read(videoThumbnailsProvider.notifier).put(id, bytes);
}

/// 共用的编码 isolate。
///
/// 以前每张封面都 `Isolate.spawn` 一次：一百多个视频就是一百多次 isolate 启动，
/// 每次都要重新准备 image 包那一堆表；而且 `port.first` 收完一条消息后
/// ReceivePort 不会自己关，等于每张图漏一个端口。现在起一个常驻工人按 job id
/// 回结果 —— 编码本身只有十几毫秒，串行做完全够，还能避免 5 路同时各解一张
/// 一兆的位图。
class _Encoder {
  _Encoder._();

  static final Map<int, Completer<Uint8List>> _pending =
      <int, Completer<Uint8List>>{};
  static Future<SendPort>? _starting;
  static int _nextId = 0;

  static Future<Uint8List> encode(
    Uint8List pixels,
    int width,
    int height,
    int rotation,
  ) async {
    final SendPort port = await (_starting ??= _start());
    final int id = _nextId++;
    final Completer<Uint8List> result = Completer<Uint8List>();
    _pending[id] = result;
    port.send(_EncodeJob(id, pixels, width, height, rotation));
    return result.future;
  }

  static Future<SendPort> _start() async {
    final ReceivePort inbox = ReceivePort();
    final ReceivePort lifecycle = ReceivePort();
    final Completer<SendPort> ready = Completer<SendPort>();
    inbox.listen((Object? message) {
      if (message is SendPort) {
        if (!ready.isCompleted) ready.complete(message);
      } else if (message is _EncodeResult) {
        _pending.remove(message.id)?.complete(message.bytes);
      }
    });
    // 工人意外退出（比如原生 OOM）时，别让排队的请求永远挂着：在跑的按失败
    // 收尾，句柄清掉，下一张图重新起一个。
    lifecycle.listen((Object? message) {
      if (!ready.isCompleted) {
        ready.completeError(StateError('encode worker failed'));
      }
      for (final Completer<Uint8List> pending in _pending.values) {
        if (!pending.isCompleted) pending.complete(Uint8List(0));
      }
      _pending.clear();
      _starting = null;
      inbox.close();
      lifecycle.close();
    });
    try {
      await Isolate.spawn(
        _encoderMain,
        inbox.sendPort,
        onExit: lifecycle.sendPort,
        onError: lifecycle.sendPort,
        errorsAreFatal: true,
      );
      return await ready.future.timeout(const Duration(seconds: 10));
    } catch (_) {
      inbox.close();
      lifecycle.close();
      _starting = null;
      rethrow;
    }
  }
}

class _EncodeJob {
  const _EncodeJob(
    this.id,
    this.pixels,
    this.width,
    this.height,
    this.rotation,
  );

  final int id;
  final Uint8List pixels;
  final int width;
  final int height;
  final int rotation;
}

class _EncodeResult {
  const _EncodeResult(this.id, this.bytes);

  final int id;
  final Uint8List bytes;
}

/// 工人：收到一张位图就转正、压到 [_thumbnailWidth]、编成 JPEG 送回去。
void _encoderMain(SendPort outbox) {
  final ReceivePort inbox = ReceivePort();
  outbox.send(inbox.sendPort);
  inbox.listen((Object? message) {
    if (message is! _EncodeJob) return;
    Uint8List bytes;
    try {
      img.Image image = img.Image.fromBytes(
        width: message.width,
        height: message.height,
        bytes: message.pixels.buffer,
        numChannels: 4,
        rowStride: message.width * 4,
      );
      final int angle = message.rotation % 360;
      if (angle != 0) image = img.copyRotate(image, angle: angle);
      final img.Image target = image.width > _thumbnailWidth
          ? img.copyResize(image, width: _thumbnailWidth)
          : image;
      bytes = img.encodeJpg(target, quality: 85);
    } catch (_) {
      bytes = Uint8List(0);
    }
    outbox.send(_EncodeResult(message.id, bytes));
  });
}
