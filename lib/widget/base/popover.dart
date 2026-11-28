import 'package:flutter_anchored_overlay/flutter_anchored_overlay.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';

class const EasyPopover({
  super.key,
  required final Widget child,
  required final Widget content,

  /// 需要「点条目后主动收起」时传一个：`controller.hide()`。
  ///
  /// 悬停弹出的气泡在点开对话框时不会自己消失（指针还停在原处），会在对话框
  /// 上方留一小块浮层挡视线。
  final PopoverController? controller,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Popover(
      triggerMode: PopoverTriggerMode.hover,
      placement: PopoverPlacement.top,
      padding: .zero,
      edgePadding: 0.0,
      controller: controller,
      content: content,
      style: PopoverStyle(radius: AppNumber.radius),
      child: MouseRegion(cursor: SystemMouseCursors.click, child: child),
    );
  }
}
