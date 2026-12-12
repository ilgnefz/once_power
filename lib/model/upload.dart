/// 输入框里「上传 txt」的标记：显示文件名，内容按行拆成前缀 / 后缀列表。
class UploadMarkInfo {
  UploadMarkInfo({required this.name, required String content})
    // Windows 的 txt 是 CRLF，Flutter 的 TextField 会把行尾的 `\r` 显示成
    // 一个可见空格：删掉它 `\n` 才换行，再按 Enter 输入的却是纯 `\n`，空格
    // 就没了。在源头统一成 LF —— 编辑弹窗和 items 拆分都拿到干净内容，
    // 保存回去也不会把 `\r` 带回来。
    : content = content.replaceAll('\r\n', '\n');

  /// 显示在输入框里的文件名（含后缀）。
  final String name;

  /// 文件内容，换行统一为 `\n`。
  final String content;

  /// 拆成前缀 / 后缀列表，和旧版 `stringToList` 一致：
  /// - 有换行：按行拆（构造时已去掉 `\r`，这里再兜底处理粘贴进来的孤立 `\r`）；
  /// - 只有一行但有空格：按空格拆；
  /// - 都没有：空列表，此时只用输入框里手输的内容。
  List<String> get items {
    if (content.contains('\n')) {
      return content
          .split('\n')
          .map((String line) => line.replaceAll('\r', ''))
          .toList();
    }
    if (content.contains(' ')) return content.trim().split(' ');
    return const <String>[];
  }
}
