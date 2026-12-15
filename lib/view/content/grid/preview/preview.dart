import 'dart:async';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/core/select.dart';
import 'package:once_power/model/file.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/provider/thumbnail.dart';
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
  /// 翻页后让当前图先抢到解码线程，再启动预加载。
  static const Duration _preloadDelay = Duration(milliseconds: 80);

  late int index;
  late FileInfo file;
  List<FileInfo> list = [];
  Timer? _preloadTimer;

  /// 上一次翻页方向：沿翻页方向多铺一张，等于给下一张两倍解码时间。
  bool _forward = true;

  /// 是否翻过页。首次打开要靠封面接住 Hero 转场；翻页后视频常常几十毫秒
  /// 就初始化完，先闪一张封面反而怪，这时让封面延迟出现。
  bool _switched = false;

  /// 上一张：淡入新图时垫在底下并保持不透明，避免交叉淡化时透出黑底。
  /// 淡入结束后清掉。
  FileInfo? _previous;

  /// 预加载预算：留 1/4 给当前图和列表滚动，其余给邻近几张。
  /// 512MB 缓存下是 384MB ≈ 3 张 25MP，和原来的张数一致；
  /// 换成 50MP 大图就自动只剩 1 张，而不是整张不预加载。
  ///
  /// 以前是按「文件 > 30MB 或像素 > 25MP 就整张跳过」判断的，结果高像素
  /// 大图永远进不了预加载。改成逐张扣预算：大图少预加载几张，而不是不预加载。
  int get _preloadBudget => imageCache.maximumSizeBytes * 3 ~/ 4;

  /// 解码后的内存占用：RGBA 每像素 4 字节。
  /// 不能用文件大小估算 —— 高压缩 JPEG 可能只有几 MB，解码后却有几十 MP。
  int _decodedBytes(FileInfo target) {
    final VisualInfo? visual = target.visual;
    if (visual == null || visual.width <= 0 || visual.height <= 0) return 0;
    return visual.width * visual.height * 4;
  }

  /// 转场期间先不画左右箭头：Hero 把整块内容放大时箭头会提前冒出来，
  /// 看着像格子里的封面变成了纯色块。等路由动画结束再淡入。
  bool _showArrows = false;
  Animation<double>? _routeAnimation;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routeAnimation != null) return;
    final Animation<double>? animation = ModalRoute.of(context)?.animation;
    if (animation == null) {
      _showArrows = true;
      return;
    }
    _routeAnimation = animation;
    animation.addStatusListener(_onRouteStatus);
    if (animation.isCompleted) _showArrows = true;
  }

  void _onRouteStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) return;
    // 路由 200ms，Hero 飞行约 300ms：再留一小段，箭头不会压在飞行末尾。
    Timer(const Duration(milliseconds: 60), () {
      if (mounted) setState(() => _showArrows = true);
    });
  }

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
    _routeAnimation?.removeStatusListener(_onRouteStatus);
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
    // 按翻页方向逐张扣预算：下一张优先，预算不够就跳过后面那张。
    // 单张就超过总预算的超大图仍然放弃 —— 塞进去也会立刻把当前图挤掉。
    int budget = _preloadBudget;
    for (final int i in targets) {
      final FileInfo target = list[i];
      if (target.fileType == FileType.video || target.isSvg) continue;
      if (target.fileType != FileType.image &&
          !target.isAvif &&
          !target.needsCover) {
        continue;
      }
      final int bytes = _decodedBytes(target);
      if (bytes > 0) {
        if (bytes > budget) continue;
        budget -= bytes;
      }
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

    final thumbnail = target.visual?.thumbnail;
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
    _previous = file;
    file = list[index];
    _forward = true;
    _switched = true;
    setState(() {});
    _preloadNeighbors();
  }

  void prev() {
    index = index > 0 ? index - 1 : list.length - 1;
    _previous = file;
    file = list[index];
    _forward = false;
    _switched = true;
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
    _previous = file;
    file = rest[index];
    _switched = true;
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

  /// 淡入结束：丢掉垫底的上一张，之后只留当前这张。
  void _onFadeEnd() {
    if (!mounted || _previous == null) return;
    setState(() => _previous = null);
  }

  /// 视频 / svg / 位图各走各的渲染。key 用文件 id，切换文件时
  /// 淡入动画才认得出换了内容。
  Widget _preview(FileInfo file, Uint8List? videoCover) {
    if (file.fileType == FileType.video) {
      return PreviewVideo(
        key: ValueKey(file.id),
        id: file.id,
        file: file.path,
        // 和网格里那一格用同一张封面：首次打开时接住 Hero 转场；
        // 翻页后由 PreviewVideo 延迟画它，视频快就直接看到视频。
        thumbnail: videoCover ?? file.visual?.thumbnail,
        delayCover: _switched,
      );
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

  Widget _arrow({
    required AlignmentGeometry alignment,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Align(
      alignment: alignment,
      child: ClickIcon(
        icon: icon,
        color: Colors.white,
        size: 32.0,
        iconSize: 24.0,
        shadows: const [
          BoxShadow(color: Colors.black54, blurRadius: 8, spreadRadius: 2),
        ],
        onPressed: onPressed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 封面是后台队列异步写回文件的，这里跟着列表刷新：否则 psd 会一直停在
    // 打开那一刻的加载图，封面生成完了也不换。
    final List<FileInfo> files = ref.watch(fileListProvider);
    final int found = files.indexWhere((FileInfo e) => e.path == file.path);
    final FileInfo current = found < 0 ? file : files[found];
    // 和 VideoView 一致：后台新生成的封面优先，file.visual 是扫文件时的旧值。
    final Uint8List? videoCover = ref.watch(
      videoThumbnailsProvider.select(
        (Map<String, Uint8List> all) => all[current.id],
      ),
    );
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
          color: Colors.black,
          child: InkWell(
            onTap: () => Navigator.pop(context),
            child: Stack(
              children: [
                Center(
                  // 不用 AnimatedSwitcher：交叉淡化时新旧两张都半透明，
                  // 叠在黑底上会暗一下。这里让上一张保持不透明垫底，
                  // 只把新图从 0 淡到 1，全程亮度不变。
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (_previous != null)
                        _preview(_previous!, null),
                      TweenAnimationBuilder<double>(
                        key: ValueKey(current.id),
                        tween: Tween<double>(begin: 0, end: 1),
                        duration: const Duration(milliseconds: 150),
                        curve: Curves.easeOut,
                        onEnd: _onFadeEnd,
                        builder:
                            (
                              BuildContext context,
                              double opacity,
                              Widget? child,
                            ) => Opacity(opacity: opacity, child: child),
                        child: _preview(current, videoCover),
                      ),
                    ],
                  ),
                ),
                AnimatedOpacity(
                  opacity: _showArrows ? 1 : 0,
                  duration: const Duration(milliseconds: 150),
                  child: IgnorePointer(
                    ignoring: !_showArrows,
                    child: _arrow(
                      alignment: Alignment.centerLeft,
                      icon: CupertinoIcons.chevron_back,
                      onPressed: prev,
                    ),
                  ),
                ),
                AnimatedOpacity(
                  opacity: _showArrows ? 1 : 0,
                  duration: const Duration(milliseconds: 150),
                  child: IgnorePointer(
                    ignoring: !_showArrows,
                    child: _arrow(
                      alignment: Alignment.centerRight,
                      icon: CupertinoIcons.chevron_forward,
                      onPressed: next,
                    ),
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
