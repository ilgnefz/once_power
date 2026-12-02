import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/provider/controller.dart';
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/widget/base/icon.dart';

class ListTopButton extends ConsumerWidget {
  const ListTopButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool isGrid = ref.watch(isViewModeProvider);
    final bool isTV = ref.watch(isTVModeProvider);
    final ContentScrollControllers controllers = ref.watch(
      contentScrollProvider,
    );
    // 影视视图是第三份滚动控制器：原来只看列表 / 网格，切到影视视图后按钮
    // 拿到的是没挂载的那个，`hasClients` 为 false，点了没反应。
    final ScrollController controller = isTV
        ? controllers.tv
        : (isGrid ? controllers.grid : controllers.list);
    return _TopButton(controller: controller);
  }
}

class _TopButton extends StatefulWidget {
  const _TopButton({required this.controller});

  final ScrollController controller;

  @override
  State<_TopButton> createState() => _TopButtonState();
}

class _TopButtonState extends State<_TopButton> {
  bool _show = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onScroll);
    _sync();
  }

  @override
  void didUpdateWidget(covariant _TopButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      oldWidget.controller.removeListener(_onScroll);
      widget.controller.addListener(_onScroll);
      _sync();
    }
  }

  void _onScroll() => _sync();

  void _sync() {
    final ScrollController controller = widget.controller;
    final bool show =
        controller.hasClients && controller.offset > AppNumber.topHeight;
    if (show != _show) setState(() => _show = show);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onScroll);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: _show ? 1 : 0,
      duration: const Duration(milliseconds: 200),
      child: IgnorePointer(
        ignoring: !_show,
        child: ClickIcon(
          icon: CupertinoIcons.arrow_up_circle_fill,
          size: 24,
          iconSize: 18,
          color: Theme.of(context).iconTheme.color,
          onPressed: () {
            final ScrollController controller = widget.controller;
            if (!controller.hasClients) return;
            controller.animateTo(
              0,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
            );
          },
        ),
      ),
    );
  }
}
