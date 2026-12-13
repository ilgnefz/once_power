import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/model/upload.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:once_power/widget/base/tooltip.dart';

/// 上传 txt 后显示在输入框左侧的「文件名胶囊」。
///
/// 内容按行取用，不占输入框的文本；点一下打开内容弹窗（查看 / 编辑），移除
/// 交给输入框的清除按钮和「光标在开头按退格」。
class UploadMarkCard extends StatelessWidget {
  const UploadMarkCard({super.key, required this.info, required this.onTap});

  final UploadMarkInfo info;
  final void Function() onTap;

  @override
  Widget build(BuildContext context) {
    final Color color = Theme.of(context).colorScheme.onSurfaceVariant;
    return EasyTooltip(
      tip: info.name,
      child: InkWell(
        mouseCursor: SystemMouseCursors.click,
        onTap: onTap,
        borderRadius: .circular(AppNumber.radius),
        child: Padding(
          padding: const .only(right: AppNumber.spaceSmall),
          child: Row(
            mainAxisSize: .min,
            spacing: 2,
            children: [
              BaseIcon(icon: Icons.edit_document, size: 14.0, color: color),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 48.0),
                child: Text(
                  info.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
