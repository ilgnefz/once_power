import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/model/upload.dart';
import 'package:once_power/widget/action/textarea.dart';
import 'package:once_power/widget/base/dialog.dart';

/// 上传的 txt 内容：查看 / 编辑，保存时把新内容交给 [onSave]。
///
/// 打开入口统一在 `core/dialog.dart` 的 `showUploadTextView`。
class UploadTextDialog extends StatefulWidget {
  const UploadTextDialog({super.key, required this.info, required this.onSave});

  final UploadMarkInfo info;
  final void Function(String content) onSave;

  @override
  State<UploadTextDialog> createState() => _UploadTextDialogState();
}

class _UploadTextDialogState extends State<UploadTextDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.info.content,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return EasyDialog(
      title: widget.info.name,
      padding: const EdgeInsets.symmetric(horizontal: AppNumber.padding),
      // 多行内容：Enter 要留给换行，不能当成「保存」把弹窗关掉。
      submitOnEnter: false,
      onSave: () {
        // 没改动就不写回，省掉一次整表重算。
        if (_controller.text != widget.info.content) {
          widget.onSave(_controller.text);
        }
      },
      child: EasyTextArea(controller: _controller, hintText: ''),
    );
  }
}
