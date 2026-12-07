import 'dart:async';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/core/select.dart';
import 'package:once_power/model/file.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/view/content/grid/preview/avif.dart';
import 'package:once_power/widget/content/image.dart';
import 'package:once_power/view/content/grid/preview/image.dart';
import 'package:once_power/view/content/grid/preview/svg.dart';
import 'package:once_power/view/content/grid/preview/video.dart';
import 'package:once_power/widget/base/icon.dart';

class PreviewView extends ConsumerStatefulWidget {
  const PreviewView({super.key, required this.path});

  /// 当前要预览的文件路径。相对 index 更稳：网格是 sortList 的过滤子集，
  /// 双击传进来的下标和全量列表对不上，按路径定位才不会错位。
  final String path;

  @override
  ConsumerState<PreviewView> createState() => _PreviewViewState();
}

class _PreviewViewState extends ConsumerState<PreviewView> {
  /// 解码后的位图按 w*h*4 占内存，别把超大图也提前塞进缓存。
  /// 25MP ≈ 100MB，当前这张 + 预加载的 3 张仍在 512MB 缓存预算内。
  static final BigInt _maxPreloadBytes = BigInt.from(30 * 1024 * 1024);
  static const int _maxPreloadPixels = 25 * 1000 * 1000;

  /// 翻页后让当前图先抢到解码线程，再启动预加载。
  static const Duration _preloadDelay = Duration(milliseconds: 80);

  late int index;
  late FileInfo file;
  List<FileInfo> list = [];
  Timer? _preloadTimer;

  /// 上一次翻页方向：沿翻页方向多铺一张，等于给下一张两倍解码时间。
  bool _forward = true;

  @override
  void initState() {
    super.initState();
    list = ref.read(sortListProvider);
    final int found = list.indexWhere((FileInfo e) => e.path == widget.path);
    index = found < 0 ? 0 : found;
    file = list[index];
    // 等首帧过去、当前图已经上屏再预加载，不跟它抢解码资源。
    WidgetsBinding.instance.addPostFrameCallback((_) => _preloadNeighbors());
  }

  @override
  void dispose() {
    _preloadTimer?.cancel();
    super.dispose();
  }

  void _preloadNeighbors() {
    _preloadTimer?.cancel();
    if (!mounted || list.length < 2) return;
    _preloadTimer = Timer(_preloadDelay, _runPreload);
  }

  void _runPreload() {
    if (!mounted || list.length < 2) return;
    final int len = list.length;
    final List<int> steps = _forward
        ? <int>[index + 1, index + 2, index - 1]
        : <int>[index - 1, index - 2, index + 1];
    final Set<int> targets = <int>{};
    for (final int step in steps) {
      final int i = ((step % len) + len) % len;
      if (i != index) targets.add(i);
    }
    for (final int i in targets) {
      unawaited(_preloadAt(i));
    }
  }

  /// 按预览组件实际用的 ImageProvider 提前解码进 ImageCache。
  /// 视频要的是播放器实例、svg 是矢量按需光栅化，都不预加载。
  Future<void> _preloadAt(int i) async {
    if (!mounted || i < 0 || i >= list.length || i == index) return;
    final FileInfo target = list[i];
    if (target.fileType == FileType.video || target.isSvg) return;
    if (target.fileType != FileType.image &&
        !target.isAvif &&
        !target.needsCover) {
      return;
    }
    if (target.size > _maxPreloadBytes) return;
    final VisualInfo? visual = target.visual;
    if (visual != null && visual.width * visual.height > _maxPreloadPixels) {
      return;
    }

    final thumbnail = visual?.thumbnail;
    try {
      if (target.isAvif) {
        await precacheImage(
          FileAvifImageWithKey(File(target.path), target.id),
          context,
        );
      } else if (thumbnail != null && thumbnail.isNotEmpty) {
        // psd 只能靠封面；普通图有封面时预览也优先画它，预加载同一份才命中。
        await precacheImage(MemoryImage(thumbnail), context);
      } else if (!target.needsCover) {
        await precacheImage(
          FileImageWithKey(File(target.path), target.id),
          context,
        );
      }
      // needsCover 但封面还没生成好：这时候切过去也只会显示加载中。
    } catch (e) {
      // 预加载失败无所谓，真正切过去时组件自己会走 errorBuilder。
      debugPrint('[PreviewView] 预加载失败: ${target.path} $e');
    }
  }

  void next() {
    index = index < list.length - 1 ? index + 1 : 0;
    file = list[index];
    _forward = true;
    setState(() {});
    _preloadNeighbors();
  }

  void prev() {
    index = index > 0 ? index - 1 : list.length - 1;
    file = list[index];
    _forward = false;
    setState(() {});
    _preloadNeighbors();
  }

  /// Delete：把当前这张移出列表，然后停在原来的位置上 —— 后面那张顶上来，
  /// 不用重新打开预览。和内容区的删除一致，磁盘上的文件不动。
  void _deleteCurrent() {
    final int at = index;
    removeFiles(ref, <String>[file.id]);
    final List<FileInfo> rest = ref.read(sortListProvider);
    if (rest.isEmpty) {
      Navigator.of(context).maybePop();
      return;
    }
    list = rest;
    index = at.clamp(0, rest.length - 1);
    file = rest[index];
    setState(() {});
    _preloadNeighbors();
  }

  /// 左右 / 上下都切图：预览是全屏的，两个方向做同一件事比让人猜哪个有效好。
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowLeft:
      case LogicalKeyboardKey.arrowUp:
        prev();
      case LogicalKeyboardKey.arrowRight:
      case LogicalKeyboardKey.arrowDown:
        next();
      case LogicalKeyboardKey.delete:
        _deleteCurrent();
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  /// 视频 / svg / 位图各走各的渲染。key 用文件 id，切换文件时
  /// AnimatedSwitcher 才认得出换了内容。
  Widget _preview(FileInfo file) {
    if (file.fileType == FileType.video) {
      return PreviewVideo(key: ValueKey(file.id), id: file.id, file: file.path);
    }
    if (file.isSvg) {
      return PreviewSvg(key: ValueKey(file.id), id: file.id, file: file.path);
    }
    if (file.isAvif) {
      return PreviewAvif(key: ValueKey(file.id), id: file.id, file: file.path);
    }
    return PreviewImage(
      key: ValueKey(file.id),
      id: file.id,
      file: file.path,
      thumbnail: file.visual?.thumbnail,
      needsCover: file.needsCover,
    );
  }

  @override
  Widget build(BuildContext context) {
    // 封面是后台队列异步写回文件的，这里跟着列表刷新：否则 psd 会一直停在
    // 打开那一刻的加载图，封面生成完了也不换。
    final List<FileInfo> files = ref.watch(fileListProvider);
    final int found = files.indexWhere((FileInfo e) => e.path == file.path);
    final FileInfo current = found < 0 ? file : files[found];
    // 预览是全屏浮层，自己的焦点从头拿到尾：左右切图、Delete 移除都走这里，
    // 不会跟底下内容区的快捷键抢。
    return Focus(
      autofocus: true,
      onKeyEvent: _onKey,
      child: Hero(
        tag: current.id,
        createRectTween: (Rect? begin, Rect? end) =>
            RectTween(begin: begin, end: end),
        child: Material(
          // color: Theme.of(context).scaffoldBackgroundColor,
          color: Colors.transparent,
          child: InkWell(
            onTap: () => Navigator.pop(context),
            child: Stack(
              children: [
                Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 150),
                    child: _preview(current),
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: ClickIcon(
                    icon: CupertinoIcons.chevron_back,
                    color: Colors.white,
                    size: 32.0,
                    iconSize: 24.0,
                    shadows: const [
                      BoxShadow(
                        color: Colors.black54,
                        blurRadius: 8,
                        spreadRadius: 2,
                      ),
                    ],
                    onPressed: prev,
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: ClickIcon(
                    icon: CupertinoIcons.chevron_forward,
                    color: Colors.white,
                    size: 32.0,
                    iconSize: 24.0,
                    shadows: const [
                      BoxShadow(
                        color: Colors.black54,
                        blurRadius: 8,
                        spreadRadius: 2,
                      ),
                    ],
                    onPressed: next,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
