import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/view/content/grid/preview/image.dart';
import 'package:once_power/view/content/grid/preview/video.dart';

class PreviewView extends ConsumerStatefulWidget {
  const PreviewView({super.key, required this.path});

  /// 当前要预览的文件路径。相对 index 更稳：网格是 sortList 的过滤子集，
  /// 双击传进来的下标和全量列表对不上，按路径定位才不会错位。
  final String path;

  @override
  ConsumerState<PreviewView> createState() => _PreviewViewState();
}

class _PreviewViewState extends ConsumerState<PreviewView> {
  late int index;
  late FileInfo file;
  List<FileInfo> list = [];

  @override
  void initState() {
    super.initState();
    list = ref.read(sortListProvider);
    final int found = list.indexWhere((FileInfo e) => e.path == widget.path);
    index = found < 0 ? 0 : found;
    file = list[index];
  }

  void next() {
    index = index < list.length - 1 ? index + 1 : 0;
    file = list[index];
    setState(() {});
  }

  void prev() {
    index = index > 0 ? index - 1 : list.length - 1;
    file = list[index];
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: file.id,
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
                  child: file.fileType == FileType.video
                      ? PreviewVideo(key: ValueKey(file.id), file: file.path)
                      : PreviewImage(
                          key: ValueKey(file.id),
                          id: file.id,
                          file: file.path,
                        ),
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  icon: const Icon(CupertinoIcons.chevron_back),
                  color: Colors.white,
                  onPressed: prev,
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  icon: const Icon(CupertinoIcons.chevron_forward),
                  color: Colors.white,
                  onPressed: next,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
