/// 一次重命名（或撤销）里失败的那一条：哪条、为什么。
///
/// 通知只展示第一条的原因（卡片放不下更多），但列表本身留着完整的失败集
/// 合，方便以后接日志。
class RenameFailure({
  /// 动手前的文件名。
  required final String original,

  /// 给用户看的原因，已经翻译好。
  required final String message,
}) {
  @override
  String toString() => 'RenameFailure(original: $original, message: $message)';
}
