import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';

import 'enter_submit.dart';
import 'text.dart';

class const BaseDialog({
  super.key,
  required final Widget child,
  final double width = AppNumber.dialog,
  final double? minWidth,
  final double? maxWidth,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    ThemeData theme = Theme.of(context);
    final Color card = theme.scaffoldBackgroundColor;
    // 按卡片自己的亮度判断，而不是 theme.brightness：项目允许自定义背景，
    // 「暗色主题 + 浅色底」时跟着主题走会画出过重的深色投影。
    final bool dark =
        ThemeData.estimateBrightnessForColor(card) == Brightness.dark;
    final BorderRadius radius = .circular(AppNumber.radius);
    // 卡片和页面背景是同一个颜色（都是 scaffoldBackgroundColor），背景再一模糊
    // 两者就完全糊在一起了。阴影负责「浮起来」，1px 描边负责在阴影很淡的
    // 极端配色下也留一条边界。
    final Color edge = dark
        ? Colors.white.withValues(alpha: 0.12)
        : Colors.black.withValues(alpha: 0.06);
    return UnconstrainedBox(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.95,
          // UnconstrainedBox 会把父级约束全部解除；只给 minWidth 的话
          // maxWidth 仍是 infinity，内部 Row + Expanded 会抛
          // 「RenderFlex ... incoming width constraints are unbounded」,
          // 后续 hit test / hover 回调再抛异常就会污染 MouseTracker 状态。
          minWidth: minWidth ?? width,
          maxWidth: maxWidth ?? width,
        ).normalize(),
        child: DecoratedBox(
          // 两层阴影：小半径贴边出「厚度」，大半径铺开做「高度」。
          // 不用 Material.elevation —— 它画的是 M3 那套偏硬的多层投影，
          // 在浅色页面上一眼能看出边缘有台阶。
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: dark ? 0.45 : 0.13),
                blurRadius: 30,
                spreadRadius: 2,
                offset: const Offset(0, 10),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: dark ? 0.30 : 0.06),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Material(
            // 有 shape 时不能再传 borderRadius（Material 里二者互斥）。
            shape: RoundedRectangleBorder(
              borderRadius: radius,
              side: BorderSide(color: edge),
            ),
            color: theme.scaffoldBackgroundColor,
            child: ClipRRect(borderRadius: radius, child: child),
          ),
        ),
      ),
    );
  }
}

class const EasyDialog({
  super.key,
  required final String title,
  required final Widget child,
  final EdgeInsets? padding,
  required final void Function() onSave,
  final void Function()? onCancel,

  /// 内容更宽的弹窗（一排下拉 + 输入框的规则行）自己指定宽度。
  final double? width,

  /// 左下角的附加按钮，和右下的「取消 / 保存」同一行。
  ///
  /// 放「添加条件」这类和保存并列、但含义不是确认的动作用 —— 塞在内容末尾
  /// 会被长列表顶下去，滚到底才能点。
  final Widget? extraButton,

  /// 右下角主按钮的文字，默认「保存」。导入 / 复制这类对话框换成自己的动词。
  final String? saveLabel,

  /// 点主按钮后是否自动关闭。
  ///
  /// 需要校验（名字为空、文本解析失败）的对话框传 `false`，自己在成功时
  /// `Navigator.pop`：不然校验没过也会被关掉，用户填的内容就没了。
  final bool autoPop = true,

  /// 是否让 Enter 等同于点主按钮。
  ///
  /// 内容是多行输入框时要关掉：Enter 在那里是换行，不能被抢去保存。
  final bool submitOnEnter = true,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // 主按钮和 Enter 走同一段：先交给调用方保存，再决定是否收起弹窗。
    // 校验没过（autoPop 为 false）时调用方自己 pop，这里不越权。
    void submit() {
      onSave();
      if (autoPop) Navigator.of(context).pop();
    }

    final Widget dialog = BaseDialog(
      width: width ?? AppNumber.dialog,
      child: Padding(
        padding: const .symmetric(vertical: AppNumber.padding),
        child: Column(
          mainAxisSize: .min,
          children: [
            Container(
              padding: const .symmetric(horizontal: AppNumber.padding),
              constraints: BoxConstraints(minHeight: AppNumber.widgetHeight),
              child: BaseText(
                title,
                fontSize: 16,
                maxLines: 2,
                textAlign: .center,
              ),
            ),
            const SizedBox(height: AppNumber.spaceMedium),
            // Flexible：内容比窗口高时收缩，里面套的 SingleChildScrollView
            // 才滚得起来；直接放的话长列表会把弹窗顶出屏幕。
            Flexible(
              child: padding == null
                  ? child
                  : Padding(padding: padding!, child: child),
            ),
            const SizedBox(height: AppNumber.space),
            Padding(
              padding: const .symmetric(horizontal: AppNumber.padding),
              child: Row(
                children: [
                  ?extraButton,
                  const Spacer(),
                  TextButton(
                    onPressed: () {
                      onCancel?.call();
                      Navigator.of(context).pop();
                    },
                    child: Text(context.tr(AppL10n.dialogCancel)),
                  ),
                  const SizedBox(width: AppNumber.spaceSmall),
                  TextButton(
                    onPressed: submit,
                    child: Text(saveLabel ?? context.tr(AppL10n.dialogSave)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return submitOnEnter
        ? EnterSubmit(onSubmit: submit, child: dialog)
        : dialog;
  }
}
