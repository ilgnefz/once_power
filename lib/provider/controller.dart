import 'package:flutter/widgets.dart';
import 'package:flutter_multi_select_reorder/flutter_multi_select_reorder.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'controller.g.dart';

/// 选中状态控制器（list / grid 共用，选中跨视图保留）。
@riverpod
class SelectionController extends _$SelectionController {
  @override
  MultiSelectController build() {
    MultiSelectController controller = MultiSelectController();
    ref.onDispose(() => controller.dispose());
    return controller;
  }
}

/// list / grid 各用一个独立的滚动控制器。
///
/// 不共用：切换视图瞬间旧 view 尚未 dispose、新 view 已挂载，若共用同一
/// controller 会短暂挂到两个 ScrollView 上，触发
/// `ScrollController attached to multiple scroll views` 断言。
class ContentScrollControllers {
  ContentScrollControllers()
      : list = ScrollController(),
        grid = ScrollController();

  final ScrollController list;
  final ScrollController grid;

  void dispose() {
    list.dispose();
    grid.dispose();
  }
}

@riverpod
ContentScrollControllers contentScroll(Ref ref) {
  final ContentScrollControllers controllers = ContentScrollControllers();
  ref.onDispose(controllers.dispose);
  return controllers;
}
