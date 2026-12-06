import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// 让弹窗的「确认 / 保存」也能用 Enter 触发。
///
/// 包在弹窗根节点上：焦点落在弹窗里任何位置（包括输入框里）时按 Enter，等
/// 同于点一下主按钮；小键盘的 Enter 一样认。
///
/// 只接管 Enter，别的键原样往下传 —— 输入框里的方向键、退格、Ctrl+A 都不受
/// 影响。多行输入框自己会吃掉 Enter 换行，弹窗里没有多行输入，所以不用另做
/// 判断。
class EnterSubmit extends StatelessWidget {
  const EnterSubmit({super.key, required this.onSubmit, required this.child});

  /// 等同于主按钮（确认 / 保存）的那次调用。
  final VoidCallback onSubmit;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.enter): onSubmit,
        const SingleActivator(LogicalKeyboardKey.numpadEnter): onSubmit,
      },
      // Shortcuts 只作用于焦点子树：弹窗里没有输入框时没有人接住按键，这里
      // 自己拿一次初始焦点；有输入框时点进去，焦点移走，快捷键跟着走。
      child: Focus(autofocus: true, child: child),
    );
  }
}
