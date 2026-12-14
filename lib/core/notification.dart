import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_notification/flutter_notification.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/enmu/notification.dart';
import 'package:once_power/model/notification.dart';
import 'package:once_power/service/notification.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:once_power/widget/base/text.dart';

/// 全应用的通知出口。
///
/// 约定：
/// * 只有这个文件直接碰 `NotificationCenter`，别处一律调下面按类分好的函数；
/// * 文案全部写在这里，页面只传数量、文件名这类数据；
/// * 时长一律从 [NotificationTime] 取 —— **要改停留时间只改那个类**；
/// * 「进行中」用 `showXxxNotification` 拿一张不自动关的卡片，收尾用
///   `finishXxxNotification` 就地改文案，不要另弹一条。

/// 通知停留时长。
///
/// 全应用的时间旋钮都在这里，下面每个函数都只从这几个值里挑一个用。
abstract final class NotificationTime {
  /// 一句话就够：复制成功、还没有视频、没得改、没勾选……
  static const Duration brief = Duration(seconds: 2);

  /// 添加 / 读取完成。文件是一批批拖进来的，这条每次都会弹，停留久了挡视线。
  static const Duration readSuccess = Duration(seconds: 1);

  /// 普通结果：读取完成、保存 / 删除 / 导入这类，最多两行。
  static const Duration result = Duration(seconds: 3);

  /// 要看一会儿的整句提示：忙碌拦截、CSV 格式说明、退出提示……
  static const Duration notice = Duration(seconds: 5);

  /// 出错：默认不自动关闭，等用户自己关。
  static const Duration error = Duration(seconds: 9999);

  /// 「进行中」：0 表示不自动关（卡片不建倒计时，也不画进度条）。
  static const Duration loading = Duration.zero;
}

/// 本次运行弹过的错误，按发生顺序存着，供底部通知按钮回看。
///
/// 只活在内存里：软件一关就没了，既不写日志也不进存储。用 ValueNotifier
/// 是有意的 —— 错误可能在任何页面弹出，按钮靠它重建，不用到处找 ref。
final ValueNotifier<List<String>> runtimeErrors = ValueNotifier<List<String>>(
  <String>[],
);

void _recordError(NotificationType type, String title, String message) {
  if (type != NotificationType.error) return;
  final String text = message.isEmpty ? title : '$title\n$message';
  runtimeErrors.value = <String>[...runtimeErrors.value, text];
}

/* ------------------------------ 版式与底层 ------------------------------ */

/// 通知正文：图标 + 彩色标题 + 说明。
///
/// 三种语义（成功 / 失败 / 提示）以及「进行中」共用这一份版式，全应用的通知
/// 都从这里出。用 `custom` 而不是通知库自带的 title / message：自带那套标题
/// 是常规前景色，区分不出成功和失败。
Widget _content(
  NotificationType type,
  String title,
  String message, {
  bool loading = false,
  String? progressText,
  double? progress,
}) {
  return Row(
    spacing: AppNumber.spaceSmall,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      // 图标位固定 20×20：换成转圈时文字不会左右跳一格。
      if (loading)
        Padding(
          padding: const EdgeInsets.all(2),
          child: SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2, color: type.color),
          ),
        )
      else
        BaseIcon(svg: type.icon, color: type.color),
      Expanded(
        child: Column(
          spacing: AppNumber.spaceSmall,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            BaseText(title, color: type.color),
            // 只有标题的通知很常见（错误提示的正文就是标题），别留一行空白。
            if (message.isNotEmpty)
              BaseText(message, maxLines: null, fontSize: 13),
            // 字节进度：大文件跨盘复制时条在动，用户才不会以为卡死了。
            if (progressText != null && progress != null) ...<Widget>[
              BaseText(progressText, fontSize: 12),
              LinearProgressIndicator(value: progress, minHeight: 4),
            ],
          ],
        ),
      ),
    ],
  );
}

/// 字节数格式化成 MB 文案里的数字（一位小数，避免长尾抖动）。
String _mbText(int bytes) => (bytes / (1024 * 1024)).toStringAsFixed(1);

/// 三种语义的默认时长：成功 = 普通结果，失败 = 不自动关，提示 = 整句说明。
Duration _defaultDuration(NotificationType type) {
  switch (type) {
    case NotificationType.success:
      return NotificationTime.result;
    case NotificationType.error:
      return NotificationTime.error;
    case NotificationType.info:
      return NotificationTime.notice;
  }
}

/// 弹一条通知。[duration] 不传就用该语义的默认时长。
NotificationHandle _show(
  NotificationType type,
  String title,
  String message, {
  Duration? duration,
  Object? id,
  List<NotificationAction>? actions,
}) {
  _recordError(type, title, message);
  return NotificationCenter.custom(
    _content(type, title, message),
    id: id,
    duration: duration ?? _defaultDuration(type),
    actions: actions,
  );
}

/// 进行中：和三种提示同一套版式，左侧换成转圈，等 [_update] 收尾。
///
/// 时长用 0：卡片把「0 或负」当作不自动关闭（不建倒计时，也不画进度条）。
/// 通知库的 `kind: loading` 虽然也是永不关闭，但它会额外画一个自己的转圈
/// 图标，和正文里的图标重复。
NotificationHandle _loading(String title, String message, {Object? id}) {
  return NotificationCenter.custom(
    _content(NotificationType.info, title, message, loading: true),
    id: id,
    duration: NotificationTime.loading,
  );
}

/// 只换进行中的文案，倒计时状态不变（还是「进行中」）。
void _updateLoading(NotificationHandle handle, String title, String message) {
  handle.update(
    content: _content(NotificationType.info, title, message, loading: true),
  );
}

/// 把进行中的通知就地改成三种结果之一，并按类型重新开始倒计时。
///
/// [actions] 传空列表表示清掉进行中留下的按钮（比如「取消」）——不传则沿用
/// 原来的按钮，成功卡片上还挂着「取消」就说不通了。
void _update(
  NotificationHandle handle,
  NotificationType type,
  String title,
  String message, {
  List<NotificationAction>? actions,
  Duration? duration,
}) {
  _recordError(type, title, message);
  handle.update(
    content: _content(type, title, message),
    duration: duration ?? _defaultDuration(type),
    actions: actions,
  );
}

/// 「取消」按钮：点了不关卡片，由收尾把它改成「已取消」。
List<NotificationAction>? _cancelActions(VoidCallback? onCancel) =>
    onCancel == null
    ? null
    : <NotificationAction>[
        NotificationAction(
          label: tr(AppL10n.dialogCancel),
          onPressed: onCancel,
          closeOnTap: false,
        ),
      ];

/// 「正在搬文件」类卡片的正文：文件数进度 + 当前文件的字节进度条。
///
/// 整理、日志恢复、底部撤销都在搬文件，版式是同一套，只有标题不同，所以
/// 文案的差异只留了这一个参数。
Widget _movingContent(
  String title, {
  required int done,
  required int total,
  int? copied,
  int? size,
}) {
  // size <= 0 的多是文件夹 / 空文件，没有可比的字节总量，就不画进度条。
  final bool hasBytes = size != null && size > 0 && copied != null;
  return _content(
    NotificationType.info,
    title,
    tr(
      AppL10n.notifyOrganizeProgress,
      namedArgs: <String, String>{'count': '$done', 'total': '$total'},
    ),
    loading: true,
    progressText: hasBytes
        ? tr(
            AppL10n.notifyOrganizeBytes,
            namedArgs: <String, String>{
              'copied': _mbText(copied),
              'total': _mbText(size),
            },
          )
        : null,
    progress: hasBytes ? (copied / size).clamp(0.0, 1.0) : null,
  );
}

/* ------------------------------ 读取文件 ------------------------------ */

/// 读取固定用一个 id：上一次还没走完就被新一批顶掉时，卡片是就地改写，
/// 不会在屏幕上叠出两行进度。
const String _scanId = 'scan';

String _readCount(int count) => tr(
  AppL10n.notifyReadSuccessNum,
  namedArgs: <String, String>{'count': '$count'},
);

/// 读取中：一张「进行中」卡片，带「取消」。
///
/// 读取不像重命名那样有中间页 —— 文件是边读边往列表里追加的，进度和取消
/// 都只能挂在卡片上。取消按钮 `closeOnTap: false`：点完卡片要留着，
/// 由收尾把它改成「已取消读取」。
NotificationHandle showScanNotification({
  required int total,
  VoidCallback? onCancel,
}) => NotificationCenter.custom(
  _content(
    NotificationType.info,
    tr(AppL10n.notifyReading),
    tr(
      AppL10n.notifyReadProgress,
      namedArgs: <String, String>{'count': '0', 'total': '$total'},
    ),
    loading: true,
  ),
  id: _scanId,
  duration: NotificationTime.loading,
  actions: onCancel == null
      ? null
      : <NotificationAction>[
          NotificationAction(
            label: tr(AppL10n.dialogCancel),
            onPressed: onCancel,
            closeOnTap: false,
          ),
        ],
);

/// 把已经收进列表的条数写进卡片。调用方自己节流：列表是 16ms 一刷，
/// 卡片跟着 60fps 改文案既没必要，也会让测量布局白跑。
void updateScanProgress(
  NotificationHandle handle, {
  required int done,
  required int total,
}) {
  handle.update(
    content: _content(
      NotificationType.info,
      tr(AppL10n.notifyReading),
      tr(
        AppL10n.notifyReadProgress,
        namedArgs: <String, String>{'count': '$done', 'total': '$total'},
      ),
      loading: true,
    ),
  );
}

/// 收尾：读完给成功、取消给提示、出错给原因。
///
/// [note] 是附加在成功卡片下面的一行（日志恢复用它报「跳过 N 个」），
/// 让恢复和普通添加共用这一张卡片，不再各弹一条。
void finishScanNotification(
  NotificationHandle handle, {
  required int done,
  String? error,
  bool cancelled = false,
  String? note,
}) {
  if (error != null) {
    _update(
      handle,
      NotificationType.error,
      tr(AppL10n.notifyReadError),
      error,
      actions: const <NotificationAction>[],
    );
    return;
  }
  final String count = _readCount(done);
  _update(
    handle,
    cancelled ? NotificationType.info : NotificationType.success,
    tr(cancelled ? AppL10n.notifyReadCancelled : AppL10n.notifyReadSuccess),
    note == null || cancelled ? count : '$count\n$note',
    // 读完了「取消」就没意义了，必须显式清掉：不传会沿用进行中那张的按钮。
    actions: const <NotificationAction>[],
    duration: NotificationTime.readSuccess,
  );
}

/// 另一条批量操作（重命名 / 整理 / 撤销 / 恢复）正在搬文件。
///
/// 这几件事都要动同一批文件，一条在跑时另一条会被直接挡掉；不提示的话
/// 用户只会觉得「点了没反应」。
void showFileBusyNotification() {
  _show(
    NotificationType.info,
    tr(AppL10n.notifyFileBusy),
    '',
    duration: NotificationTime.brief,
  );
}

/// 读取还没走完就点「应用」：先到的文件会改掉，后到的还是原名，
/// 撤销记录也对不上后面的条目。
void showRenameBusyNotification() {
  _show(
    NotificationType.info,
    tr(AppL10n.notifyReading),
    tr(AppL10n.notifyRenameBusy),
  );
}

/// 读取还没走完就点「整理」：这时列表只有一半，搬完会剩下一堆没动的。
void showOrganizeBusyNotification() {
  _show(
    NotificationType.info,
    tr(AppL10n.notifyReading),
    tr(AppL10n.notifyOrganizeBusy),
  );
}

/// 读取还没走完就点「修改文件日期」，理由同上。
void showDateBusyNotification() {
  _show(
    NotificationType.info,
    tr(AppL10n.notifyReading),
    tr(AppL10n.notifyDateBusy),
  );
}

/* ------------------------------ 日志恢复 ------------------------------ */

/// 开始恢复：借读取卡片的 id。
///
/// 恢复完的文件还要走一遍读取才能进列表，而读取卡片用的是同一个 id，会就地
/// 接手这张卡 —— 屏幕上只有「正在恢复 → 读取中 → 读取完成」一条，不会先闪
/// 一句「恢复完成」再叠一张读取卡片。
///
/// 带「取消」：恢复就是反向搬文件，跨盘搬一个几 GB 的片子和整理一样慢，
/// 没进度条、没法喊停的话只能干等。
NotificationHandle showRestoreNotification({
  required String name,
  required int total,
  VoidCallback? onCancel,
}) => NotificationCenter.custom(
  _movingContent(tr(AppL10n.logRestoring), done: 0, total: total),
  id: _scanId,
  duration: NotificationTime.loading,
  actions: _cancelActions(onCancel),
);

/// 推恢复进度：第几个文件 + 当前文件的字节进度。
void updateRestoreProgress(
  NotificationHandle handle, {
  required int done,
  required int total,
  int? copied,
  int? size,
}) {
  handle.update(
    content: _movingContent(
      tr(AppL10n.logRestoring),
      done: done,
      total: total,
      copied: copied,
      size: size,
    ),
  );
}

/// 一个文件都没恢复成功（日志里的文件都删了，或者原名都被占）。
void finishRestoreFailedNotification(NotificationHandle handle) => _update(
  handle,
  NotificationType.error,
  tr(AppL10n.logRestoreFailed),
  tr(AppL10n.logRestoreMissing),
  actions: const <NotificationAction>[],
);

/// 恢复被取消：另起一条，报清已搬回的数量。
///
/// 不复用进行中那张卡片：取消后已经搬回去的文件要重新读进列表，读取要用
/// 同一个 id 的卡片，就地改写会把「已取消」这句冲掉。
void showRestoreCancelledNotification({required int restored}) {
  _show(
    NotificationType.info,
    tr(AppL10n.logRestoreCancelled),
    tr(
      AppL10n.logRestoreCancelNum,
      namedArgs: <String, String>{'count': '$restored'},
    ),
    duration: NotificationTime.result,
  );
}

/// 正在读取文件时不接日志恢复：恢复出来的文件要再读一遍才能进列表，
/// 而读取同一时间只有一个，硬塞会被忽略。
void showLogRestoreBusyNotification() {
  _show(NotificationType.info, tr(AppL10n.logRestoreBusy), '');
}

/* ------------------------------ 重命名 ------------------------------ */

/// 重命名通知固定用这个 id：连点两下 / 上一批还没收尾时不会叠出两张卡片。
const String _renameId = 'rename';

String _renameProgress(int done, int total) => tr(
  AppL10n.notifyRenameProgress,
  namedArgs: <String, String>{'count': '$done', 'total': '$total'},
);

/// 开始重命名：一张「进行中」卡片。
NotificationHandle showRenameNotification({required int total}) => _loading(
  tr(AppL10n.notifyRenaming),
  _renameProgress(0, total),
  id: _renameId,
);

/// 推进度：`已处理 M / 总数`。
void updateRenameProgress(
  NotificationHandle handle, {
  required int done,
  required int total,
}) {
  _updateLoading(
    handle,
    tr(AppL10n.notifyRenaming),
    _renameProgress(done, total),
  );
}

/// 收尾：全成功给成功提示，有失败给失败提示并带上第一条原因。
void finishRenameNotification(
  NotificationHandle handle, {
  required int total,
  required List<RenameFailure> failures,
}) {
  unawaited(NotificationService.notifyIfBackground());
  if (failures.isEmpty) {
    _update(
      handle,
      NotificationType.success,
      tr(AppL10n.notifyRenameSuccess),
      tr(
        AppL10n.notifyRenameSuccessNum,
        namedArgs: <String, String>{'count': '$total'},
      ),
    );
    return;
  }
  final RenameFailure first = failures.first;
  _update(
    handle,
    NotificationType.error,
    tr(AppL10n.notifyRenameError),
    // 具体原因只带第一条：通知是一张卡片，多几条就没地方看了。
    '${tr(AppL10n.notifyRenameErrorNum, namedArgs: <String, String>{'total': '$total', 'count': '${failures.length}'})}\n${first.original}: ${first.message}',
  );
}

/// 没得改：一条蓝色提示。
void showRenameNothingNotification() {
  _show(
    NotificationType.info,
    tr(AppL10n.notifyRenameNothing),
    '',
    duration: NotificationTime.brief,
  );
}

/* ------------------------------ 撤销（重命名 / 整理） ------------------------------ */

/// 撤销也固定一个 id。
const String _undoId = 'undo';

/// 开始撤销：和整理一样带文件数与字节进度、带「取消」。
///
/// 撤销整理就是把文件从分类文件夹搬回原目录，跨度可能是两个盘，跟整理一样慢，
/// 所以卡片也用同一套版式。
NotificationHandle showUndoNotification({
  required int total,
  VoidCallback? onCancel,
}) => NotificationCenter.custom(
  _movingContent(tr(AppL10n.notifyUndoing), done: 0, total: total),
  id: _undoId,
  duration: NotificationTime.loading,
  actions: _cancelActions(onCancel),
);

void updateUndoProgress(
  NotificationHandle handle, {
  required int done,
  required int total,
  int? copied,
  int? size,
}) {
  handle.update(
    content: _movingContent(
      tr(AppL10n.notifyUndoing),
      done: done,
      total: total,
      copied: copied,
      size: size,
    ),
  );
}

/// 撤销收尾。
///
/// [skipped] 是没撤成的（文件被挪走 / 原名被占 / 搬不动）：只要有一个就不说
/// 「已全部撤销」，但也不把它们当成错误页面去吓人 —— 用 error 语义是因为
/// 用户确实得知道有一批没回去。
void finishUndoNotification(
  NotificationHandle handle, {
  required int total,
  required int restored,
  required int skipped,
  required bool cancelled,
}) {
  unawaited(NotificationService.notifyIfBackground());
  if (cancelled) {
    _update(
      handle,
      NotificationType.info,
      tr(AppL10n.notifyUndoCancelled),
      tr(
        AppL10n.notifyUndoCancelNum,
        namedArgs: <String, String>{'count': '$restored'},
      ),
      actions: const <NotificationAction>[],
    );
    return;
  }
  if (skipped == 0) {
    _update(
      handle,
      NotificationType.success,
      tr(AppL10n.notifyUndoSuccess),
      tr(
        AppL10n.notifyUndoSuccessNum,
        namedArgs: <String, String>{'count': '$total'},
      ),
      actions: const <NotificationAction>[],
    );
    return;
  }
  _update(
    handle,
    NotificationType.error,
    tr(AppL10n.notifyUndoError),
    tr(
      AppL10n.notifyUndoErrorNum,
      namedArgs: <String, String>{'total': '$total', 'count': '$skipped'},
    ),
    actions: const <NotificationAction>[],
  );
}

/// 没有可撤销的操作（记录都在，但勾选的那几个没动过 / 一个都没勾）。
void showUndoNothingNotification() {
  _show(
    NotificationType.info,
    tr(AppL10n.notifyUndoNothing),
    '',
    duration: NotificationTime.brief,
  );
}

/* ------------------------------ 整理文件 ------------------------------ */

/// 整理也固定一个 id：连点两下「应用整理」时，卡片是就地改写。
const String _organizeId = 'organize';

/// 开始整理。
///
/// 和读取一样没有中间页 —— 列表一直摆在那里，进度只能在卡片上看。带「取消」
/// 按钮：跨盘搬大文件可能要几十秒，得让人能喊停。取消是「停止后续」，已经
/// 搬走的不回滚（回滚更难、也更容易误删），语义和读取取消一致。
NotificationHandle showOrganizeNotification({
  required int total,
  VoidCallback? onCancel,
}) => NotificationCenter.custom(
  _movingContent(tr(AppL10n.notifyOrganizing), done: 0, total: total),
  id: _organizeId,
  duration: NotificationTime.loading,
  actions: _cancelActions(onCancel),
);

void updateOrganizeProgress(
  NotificationHandle handle, {
  required int done,
  required int total,
  int? copied,
  int? size,
}) {
  handle.update(
    content: _movingContent(
      tr(AppL10n.notifyOrganizing),
      done: done,
      total: total,
      copied: copied,
      size: size,
    ),
  );
}

void finishOrganizeNotification(
  NotificationHandle handle, {
  required int total,
  required int moved,
  required List<RenameFailure> failures,
  bool cancelled = false,
}) {
  unawaited(NotificationService.notifyIfBackground());
  if (cancelled) {
    // 取消是主动喊停，不算失败；已搬走的数量照实报，让人知道停在了哪。
    _update(
      handle,
      NotificationType.info,
      tr(AppL10n.notifyOrganizeCancelled),
      tr(
        AppL10n.notifyOrganizeCancelNum,
        namedArgs: <String, String>{'count': '$moved'},
      ),
      actions: const <NotificationAction>[],
    );
    return;
  }
  if (failures.isEmpty) {
    _update(
      handle,
      NotificationType.success,
      tr(AppL10n.notifyOrganizeSuccess),
      tr(
        AppL10n.notifyOrganizeSuccessNum,
        namedArgs: <String, String>{'count': '$moved'},
      ),
      // 清掉进行中的「取消」按钮，免得完成后还挂着一个没用的按钮。
      actions: const <NotificationAction>[],
    );
    return;
  }
  final RenameFailure first = failures.first;
  _update(
    handle,
    NotificationType.error,
    tr(AppL10n.notifyOrganizeError),
    '${tr(AppL10n.notifyOrganizeErrorNum, namedArgs: <String, String>{'total': '$total', 'count': '${failures.length}'})}\n${first.original}: ${first.message}',
    actions: const <NotificationAction>[],
  );
}

/// 配置不全（目标文件夹 / 组文件夹 / 类型文件夹为空）时的一条错误。
void showOrganizeConfigNotification(String message) {
  _show(NotificationType.error, tr(AppL10n.notifyOrganizeError), message);
}

/// 一个勾选的文件都没有。
void showOrganizeNothingNotification() {
  _show(
    NotificationType.info,
    tr(AppL10n.notifyOrganizeNothing),
    '',
    duration: NotificationTime.brief,
  );
}

/* ------------------------------ 删除 ------------------------------ */

/// 没勾选任何文件，删除按钮点了也没事可做。
void showDeleteNothingCheckedNotification() {
  _show(
    NotificationType.info,
    tr(AppL10n.notifyDeleteNothingChecked),
    '',
    duration: NotificationTime.brief,
  );
}

/// 勾选的文件夹里一个空文件夹都没有。
void showDeleteNothingNotification() {
  _show(
    NotificationType.info,
    tr(AppL10n.notifyDeleteNothing),
    '',
    duration: NotificationTime.brief,
  );
}

void showDeleteNotification(String message) {
  _show(NotificationType.success, tr(AppL10n.notifyDeleteSuccess), message);
}

void showDeleteErrorNotification(String message) {
  _show(NotificationType.error, tr(AppL10n.notifyDeleteError), message);
}

/* ------------------------------ 修改文件日期 ------------------------------ */

/// 日期修改固定一个 id：连点两下不会叠出两张卡片。
NotificationHandle showDateModifyNotification({required int total}) => _loading(
  tr(AppL10n.notifyModifyingDate),
  _dateProgress(0, total),
  id: 'modifyDate',
);

String _dateProgress(int done, int total) => tr(
  AppL10n.notifyDateProgress,
  namedArgs: <String, String>{'count': '$done', 'total': '$total'},
);

void updateDateModifyProgress(
  NotificationHandle handle, {
  required int done,
  required int total,
}) {
  _updateLoading(
    handle,
    tr(AppL10n.notifyModifyingDate),
    _dateProgress(done, total),
  );
}

void finishDateModifyNotification(
  NotificationHandle handle, {
  required int total,
  required int done,
  required List<RenameFailure> failures,
}) {
  unawaited(NotificationService.notifyIfBackground());
  if (failures.isEmpty) {
    _update(
      handle,
      NotificationType.success,
      tr(AppL10n.notifyDateSuccess),
      tr(
        AppL10n.notifyDateSuccessNum,
        namedArgs: <String, String>{'count': '$done'},
      ),
    );
    return;
  }
  final RenameFailure first = failures.first;
  _update(
    handle,
    NotificationType.error,
    tr(AppL10n.notifyDateError),
    '${tr(AppL10n.notifyDateErrorNum, namedArgs: <String, String>{'total': '$total', 'count': '${failures.length}'})}\n${first.original}: ${first.message}',
  );
}

/* ------------------------------ 视图模式 ------------------------------ */

/// 切到网格视图时移除了多少条 grid 显示不了的文件。
///
/// 一条都没移除就什么都不弹：用户只是切视图，没必要每次都报「移除 0 个」。
void showFilterNotification(int count) {
  if (count <= 0) return;
  _show(
    NotificationType.success,
    tr(AppL10n.notifyViewFilter),
    tr(
      AppL10n.notifyViewFilterNum,
      namedArgs: <String, String>{'count': '$count'},
    ),
  );
}

/// 复制了某条文件的完整路径。
void showFilterCopyNotification(String path) {
  _show(
    NotificationType.info,
    tr(AppL10n.filterCopy),
    path,
    duration: NotificationTime.brief,
  );
}

/* ------------------------------ 影视模式 ------------------------------ */

/// 进影视模式时移除了多少条非视频文件（影视只处理视频）。
void showTVFilterNotification(int count) {
  if (count <= 0) return;
  _show(
    NotificationType.success,
    tr(AppL10n.notifyTVFilter),
    tr(
      AppL10n.notifyTVFilterNum,
      namedArgs: <String, String>{'count': '$count'},
    ),
  );
}

/// 「还没有视频」：添加分组和获取信息两个按钮在列表为空时都会弹它。
void showTVEmptyNotification() {
  _show(
    NotificationType.info,
    tr(AppL10n.tvNoVideo),
    '',
    duration: NotificationTime.brief,
  );
}

/// 已经有同名分组了，同一个名字不能再建一个。
void showTVGroupExistsNotification(String name) {
  _show(
    NotificationType.info,
    tr(AppL10n.tvGroupExists, namedArgs: <String, String>{'name': name}),
    '',
    duration: NotificationTime.brief,
  );
}

/* ------------------------------ CSV 与日志表格 ------------------------------ */

/// CSV 改名被「影视模式 / 修改文件日期」顶掉了。
///
/// 必须明说一句：映射表是用户上传的，清掉之前没有任何确认步骤，静默丢掉
/// 会让人以为下次切回来还能接着用。
void showCSVExitNotification() {
  _show(
    NotificationType.info,
    tr(AppL10n.notifyCSVExit),
    tr(AppL10n.notifyCSVExitInfo),
  );
}

/// 整理模式下不允许上传 CSV（对齐旧项目的拦截）。
void showCSVWarningNotification() {
  _show(
    NotificationType.info,
    tr(AppL10n.csvWarningTitle),
    tr(AppL10n.csvWarning),
  );
}

/// CSV 不是「每行两列」的合规格式。
void showCSVDecodeErrorNotification() {
  _show(
    NotificationType.error,
    tr(AppL10n.csvDecodeErrorTitle),
    tr(AppL10n.csvDecodeError),
  );
}

/// 日志里一行 `原名 <=====> 新名` 都没有。
void showLogDecodeErrorNotification() {
  _show(
    NotificationType.error,
    tr(AppL10n.csvDecodeErrorTitle),
    tr(AppL10n.logDecodeError),
  );
}

/* ------------------------------ 高级预设 ------------------------------ */

/// 一个预设都没有，导出没有意义，也不开空对话框。
void showPresetNoneNotification() {
  _show(
    NotificationType.info,
    tr(AppL10n.presetNone),
    tr(AppL10n.presetExportDesc),
  );
}

/// 预设名为空。
void showPresetNameEmptyNotification() {
  _show(NotificationType.error, tr(AppL10n.presetNameEmpty), '');
}

/// 当前一条指令都没有，存成预设是空壳。
void showPresetMenuEmptyNotification() {
  _show(NotificationType.error, tr(AppL10n.presetMenuEmpty), '');
}

/// 复制为空：没有可导出的内容。
void showPresetCopyEmptyNotification() {
  _show(NotificationType.error, tr(AppL10n.presetCopyEmpty), '');
}

/// 编解码失败，[message] 是 View 层根据错误类型翻好的那句话。
void showPresetImportErrorNotification(String message) {
  _show(NotificationType.error, message, '');
}

/// 导入的预设全都和现有的重名，一个都没加进去。
void showPresetAllDuplicateNotification() {
  _show(NotificationType.info, tr(AppL10n.presetAllDuplicate), '');
}

/// 改了一套已有预设的名字。
void showPresetUpdatedNotification(String name) {
  _show(
    NotificationType.success,
    tr(AppL10n.presetSaved, namedArgs: <String, String>{'name': name}),
    tr(AppL10n.presetRenameDesc),
  );
}

/// 新建了一套预设，[menus] 是里面有几条指令。
void showPresetCreatedNotification(String name, {required int menus}) {
  _show(
    NotificationType.success,
    tr(AppL10n.presetSaved, namedArgs: <String, String>{'name': name}),
    tr(AppL10n.presetTotal, namedArgs: <String, String>{'count': '$menus'}),
  );
}

/// 现有预设的编码已经写进剪贴板。
void showPresetCopiedNotification() {
  _show(
    NotificationType.success,
    tr(AppL10n.presetCopied),
    '',
    duration: NotificationTime.brief,
  );
}

/// 预设文本已写进 [path] 对应的 txt 文件。
void showPresetExportedNotification(String path) {
  _show(
    NotificationType.success,
    tr(AppL10n.presetExported, namedArgs: <String, String>{'path': path}),
    '',
  );
}

/// 写盘失败，[err] 是底层错误。
void showPresetExportFailedNotification(String err) {
  _show(
    NotificationType.error,
    tr(AppL10n.presetExportFailed, namedArgs: <String, String>{'err': err}),
    '',
  );
}

/// 读取导入 txt 失败，[err] 是底层错误。
void showPresetImportTxtErrorNotification(String err) {
  _show(
    NotificationType.error,
    tr(AppL10n.presetImportTxtError, namedArgs: <String, String>{'err': err}),
    '',
  );
}

/// 导入了 [added] 套，[skipped] 套因为重名跳过。
void showPresetImportedNotification({
  required int added,
  required int skipped,
}) {
  _show(
    NotificationType.success,
    tr(
      AppL10n.presetImportDone,
      namedArgs: <String, String>{'count': '$added'},
    ),
    skipped > 0
        ? tr(
            AppL10n.presetImportSkip,
            namedArgs: <String, String>{'count': '$skipped'},
          )
        : '',
  );
}

/// 点击预设：整套替换当前指令。
void showPresetAppliedNotification(String name, {required int menus}) {
  _show(
    NotificationType.success,
    tr(AppL10n.presetApplied, namedArgs: <String, String>{'name': name}),
    tr(AppL10n.presetTotal, namedArgs: <String, String>{'count': '$menus'}),
  );
}

/// 追加预设：并到当前指令后面，所以标题会清空。
void showPresetAppendedNotification(String name, {required int menus}) {
  _show(
    NotificationType.success,
    tr(AppL10n.presetAppended, namedArgs: <String, String>{'count': '$menus'}),
    name,
  );
}

/* ------------------------------ 分组 ------------------------------ */

/// 设组时名字留空（「只管组名」的路径会直接关掉，不弹这条）。
void showGroupEmptyNotification() {
  _show(NotificationType.error, tr(AppL10n.groupEmpty), '');
}

/// 「全部」在文件上表示不分组、在菜单里表示不限组，不能当普通组名。
void showGroupReservedNotification() {
  _show(NotificationType.error, tr(AppL10n.groupReserved), '');
}

/* ------------------------------ 视频封面 ------------------------------ */

/// 预览里截的当前帧已经写成这个视频的封面。
void showCoverUpdatedNotification() {
  _show(
    NotificationType.success,
    tr(AppL10n.previewCoverUpdated),
    tr(AppL10n.previewCoverUpdatedBody),
  );
}

/// 截帧失败（解码出错 / 播放器没准备好）。
void showCoverFailedNotification() {
  _show(
    NotificationType.error,
    tr(AppL10n.previewCoverFailed),
    tr(AppL10n.previewCoverFailedBody),
  );
}

/* ------------------------------ 日志页 ------------------------------ */

/// 删日志文件失败（文件被占用之类）。删的是日志本身，磁盘上的文件不动。
void showLogDeleteFailedNotification(String name) {
  _show(NotificationType.error, tr(AppL10n.logDeleteFailed), name);
}

void showLogDeleteDoneNotification(String name) {
  _show(NotificationType.success, tr(AppL10n.logDeleteDone), name);
}

/// 打不开日志目录：系统文件管理器没起来。
void showLogOpenFailedNotification() {
  _show(NotificationType.error, tr(AppL10n.logOpenFailed), '');
}

/* ------------------------------ 地图服务 ------------------------------ */

/// 这家服务商要 Key，输入框却是空的（不需要 Key 的会自动跳过校验）。
void showMapKeyEmptyNotification() {
  _show(NotificationType.info, tr(AppL10n.mapEmpty), '');
}

/// 用样例坐标逆地理编码失败，[message] 是服务商给的原始原因。
void showMapVerifyFailedNotification(String message) {
  _show(NotificationType.error, tr(AppL10n.mapFail), message);
}

/// 校验通过，[address] 就是样例坐标查出来的地址。
void showMapVerifySuccessNotification(String address) {
  _show(NotificationType.success, tr(AppL10n.mapOk), address);
}

/// 地址缓存已清空。
void showMapClearedNotification() {
  _show(
    NotificationType.success,
    tr(AppL10n.mapCleared),
    '',
    duration: NotificationTime.brief,
  );
}

/* ------------------------------ 打开文件 / 暂存 ------------------------------ */

/// 在系统里定位文件失败：文件不在了，或者调用资源管理器出错。
void showOpenErrorNotification(String message) {
  _show(NotificationType.error, tr(AppL10n.dialogOpenError), message);
}

/// 暂存 / 取出这一对操作失败。
void showStashErrorNotification() {
  _show(
    NotificationType.error,
    tr(AppL10n.stashError),
    tr(AppL10n.stashErrorInfo),
  );
}
