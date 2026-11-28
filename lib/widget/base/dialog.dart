import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';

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
        child: Material(
          borderRadius: .circular(AppNumber.radius),
          color: theme.scaffoldBackgroundColor,
          child: ClipRRect(
            borderRadius: .circular(AppNumber.radius),
            child: child,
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

  /// 右下角主按钮的文字，默认「保存」。导入 / 复制这类对话框换成自己的动词。
  final String? saveLabel,

  /// 点主按钮后是否自动关闭。
  ///
  /// 需要校验（名字为空、文本解析失败）的对话框传 `false`，自己在成功时
  /// `Navigator.pop`：不然校验没过也会被关掉，用户填的内容就没了。
  final bool autoPop = true,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BaseDialog(
      child: Padding(
        padding: const .symmetric(vertical: AppNumber.padding),
        child: Column(
          mainAxisSize: .min,
          children: [
            SizedBox(
              height: AppNumber.widgetHeight,
              child: BaseText(title, fontSize: 16),
            ),
            const SizedBox(height: AppNumber.spaceMedium),
            padding == null ? child : Padding(padding: padding!, child: child),
            const SizedBox(height: AppNumber.space),
            Padding(
              padding: const .symmetric(horizontal: AppNumber.padding),
              child: OverflowBar(
                alignment: .end,
                spacing: AppNumber.spaceSmall,
                children: [
                  TextButton(
                    onPressed: () {
                      onCancel?.call();
                      Navigator.of(context).pop();
                    },
                    child: Text(context.tr(AppL10n.dialogCancel)),
                  ),
                  TextButton(
                    onPressed: () {
                      onSave();
                      if (autoPop) Navigator.of(context).pop();
                    },
                    child: Text(saveLabel ?? context.tr(AppL10n.dialogSave)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
