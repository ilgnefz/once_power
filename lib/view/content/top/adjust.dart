import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:once_power/constant/icon.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/provider/value.dart';
import 'package:once_power/widget/base/dialog.dart';
import 'package:once_power/widget/base/frosted_dialog.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:once_power/widget/base/input.dart';

/// 视图顶部的图片大小入口：左键减一档、右键加一档，长按打开自定义输入框。
class AdjustImage extends ConsumerWidget {
  const AdjustImage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ClickIcon(
      svg: AppIcons.adjustImage,
      iconSize: 22.0,
      tip: context.tr(AppL10n.dialogImage),
      onPressed: () => ref.read(viewImageWidthProvider.notifier).step(false),
      onSecondaryTap: () =>
          ref.read(viewImageWidthProvider.notifier).step(true),
      onLongPress: () => showFrostedDialog<void>(
        context: context,
        builder: (_) => ImageSizeDialog(
          initial: ref.read(viewImageWidthProvider),
          onSave: (int value) =>
              ref.read(viewImageWidthProvider.notifier).update(value),
        ),
      ),
    );
  }
}

/// 自定义宽度：普通数字输入框，想填多少填多少。
class ImageSizeDialog extends ConsumerStatefulWidget {
  const ImageSizeDialog({
    required this.initial,
    required this.onSave,
    super.key,
  });

  final int initial;
  final ValueChanged<int> onSave;

  @override
  ConsumerState<ImageSizeDialog> createState() => _ImageSizeDialogState();
}

class _ImageSizeDialogState extends ConsumerState<ImageSizeDialog> {
  late final TextEditingController controller = TextEditingController(
    text: '${widget.initial}',
  );

  /// 点档位：填进输入框，保存仍由「保存」按钮统一处理。
  void setValue(String value) => setState(() => controller.text = value);

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return EasyDialog(
      title: context.tr(AppL10n.dialogImage),
      padding: .zero,
      autoPop: false,
      child: Column(
        spacing: AppNumber.spaceMedium,
        mainAxisSize: .min,
        crossAxisAlignment: .start,
        children: [
          Container(
            margin: const .symmetric(horizontal: AppNumber.padding),
            height: AppNumber.widgetHeight,
            padding: const .symmetric(horizontal: AppNumber.paddingMedium),
            decoration: BoxDecoration(
              color: theme.inputDecorationTheme.fillColor,
              borderRadius: .circular(AppNumber.radius),
              border: Border.all(
                color: theme.inputDecorationTheme.outlineBorder!.color,
                width: theme.inputDecorationTheme.outlineBorder!.width,
              ),
            ),
            alignment: .center,
            child: BaseInput(
              hintText: context.tr(AppL10n.dialogImageHint),
              controller: controller,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*')),
              ],
              onChanged: (_) => setState(() {}),
            ),
          ),
          Padding(
            padding: const .symmetric(horizontal: AppNumber.padding),
            child: Wrap(
              spacing: AppNumber.spaceMedium,
              runSpacing: AppNumber.spaceMedium,
              children: [
                for (final int size in AppNumber.imageSizes)
                  _SizeChip(label: '$size', onPressed: () => setValue('$size')),
              ],
            ),
          ),
        ],
      ),
      onSave: () {
        final int? value = int.tryParse(controller.text.trim());
        if (value == null) return;
        widget.onSave(value);
        Navigator.of(context).pop();
      },
    );
  }
}

/// 档位按钮：必须按文字收缩宽度。用 `Row(mainAxisSize: .min)` 裹住文字，
/// 不能像 `EasyClickText` 那样用带 `alignment` 的 `Container` —— 后者有界宽度
/// 下会撑满，放进 `Wrap` 就一个档位占一整行。
class _SizeChip extends StatelessWidget {
  const _SizeChip({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final BorderRadius radius = .circular(AppNumber.radiusSmall);
    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        onTap: onPressed,
        borderRadius: radius,
        mouseCursor: SystemMouseCursors.click,
        child: Padding(
          padding: const .symmetric(
            horizontal: AppNumber.paddingMedium,
            vertical: 6.0,
          ),
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.primaryColor,
            ),
          ),
        ),
      ),
    );
  }
}
