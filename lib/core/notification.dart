import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_notification/flutter_notification.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/enmu/notification.dart';
import 'package:once_power/model/notification.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:once_power/widget/base/text.dart';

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
          ],
        ),
      ),
    ],
  );
}

void baseNotification(NotificationType type, String title, String message) {
  NotificationCenter.custom(
    _content(type, title, message),
    duration: type.duration,
  );
}

void showSuccessNotification(String title, String message) =>
    baseNotification(NotificationType.success, title, message);

void showErrorNotification(String title, String message) =>
    baseNotification(NotificationType.error, title, message);

void showInfoNotification(String title, String message) =>
    baseNotification(NotificationType.info, title, message);

/// 进行中：和三种提示同一套版式，左侧换成转圈，等 [updateNotification] /
/// [updateLoadingNotification] 收尾。
///
/// 时长用 0：卡片把「0 或负」当作不自动关闭（不建倒计时，也不画进度条）。
/// 通知库的 `kind: loading` 虽然也是永不关闭，但它会额外画一个自己的转圈
/// 图标，和正文里的图标重复。
NotificationHandle showLoadingNotification(
  String title,
  String message, {
  Object? id,
}) {
  return NotificationCenter.custom(
    _content(NotificationType.info, title, message, loading: true),
    id: id,
    duration: Duration.zero,
  );
}

/// 只换进行中的文案，倒计时状态不变（还是「进行中」）。
void updateLoadingNotification(
  NotificationHandle handle,
  String title,
  String message,
) {
  handle.update(
    content: _content(NotificationType.info, title, message, loading: true),
  );
}

/// 把进行中的通知就地改成三种结果之一，并按类型重新开始倒计时。
///
/// [actions] 传空列表表示清掉进行中留下的按钮（比如「取消」）——不传则沿用
/// 原来的按钮，成功卡片上还挂着「取消」就说不通了。
void updateNotification(
  NotificationHandle handle,
  NotificationType type,
  String title,
  String message, {
  List<NotificationAction>? actions,
}) {
  handle.update(
    content: _content(type, title, message),
    duration: type.duration,
    actions: actions,
  );
}

void showOpenErrorNotification(String message) {
  showErrorNotification(tr(AppL10n.dialogOpenError), message);
}

void showStashErrorNotification() {
  showErrorNotification(tr(AppL10n.stashError), tr(AppL10n.stashErrorInfo));
}

/* ------------------------------ 读取文件 ------------------------------ */

/// 读取也固定用一个 id：上一次还没走完就被新一批顶掉时，卡片是就地改写，
/// 不会在屏幕上叠出两行进度。
const String _scanId = 'scan';

String _readCount(int count) => tr(
  AppL10n.notifyReadSuccessNum,
  namedArgs: <String, String>{'count': '$count'},
);

/// 开始读取：一张「进行中」卡片，带「取消」。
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
  duration: Duration.zero,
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
    updateNotification(
      handle,
      NotificationType.error,
      tr(AppL10n.notifyReadError),
      error,
      actions: const <NotificationAction>[],
    );
    return;
  }
  final String count = _readCount(done);
  updateNotification(
    handle,
    cancelled ? NotificationType.info : NotificationType.success,
    tr(cancelled ? AppL10n.notifyReadCancelled : AppL10n.notifyReadSuccess),
    note == null || cancelled ? count : '$count\n$note',
    // 读完了「取消」就没意义了，必须显式清掉：不传会沿用进行中那张的按钮。
    actions: const <NotificationAction>[],
  );
}

/* ------------------------------ 日志恢复 ------------------------------ */

/// 开始恢复：借读取卡片的 id。
///
/// 恢复完的文件还要走一遍读取才能进列表，而读取卡片用的是同一个 id，会就地
/// 接手这张卡 —— 屏幕上只有「正在恢复 → 读取中 → 读取完成」一条，不会先闪
/// 一句「恢复完成」再叠一张读取卡片。
NotificationHandle showRestoreNotification(String name) =>
    showLoadingNotification(tr(AppL10n.logRestoring), name, id: _scanId);

/// 一个文件都没恢复成功（日志里的文件都删了，或者原名都被占）。
void finishRestoreFailedNotification(NotificationHandle handle) =>
    updateNotification(
      handle,
      NotificationType.error,
      tr(AppL10n.logRestoreFailed),
      tr(AppL10n.logRestoreMissing),
      actions: const <NotificationAction>[],
    );

/* ------------------------------ 整理文件 ------------------------------ */
/// 整理也固定一个 id：连点两下「应用整理」时，卡片是就地改写。
const String _organizeId = 'organize';

/// 开始整理。
///
/// 和读取一样没有中间页 —— 列表一直摆在那里，进度只能在卡片上看。整理不能
/// 中途取消（一个文件已经搬走了，停在一半更糟），所以这里不带 action。
NotificationHandle showOrganizeNotification({required int total}) =>
    NotificationCenter.custom(
      _content(
        NotificationType.info,
        tr(AppL10n.notifyOrganizing),
        tr(
          AppL10n.notifyOrganizeProgress,
          namedArgs: <String, String>{'count': '0', 'total': '$total'},
        ),
        loading: true,
      ),
      id: _organizeId,
      duration: Duration.zero,
    );

void updateOrganizeProgress(
  NotificationHandle handle, {
  required int done,
  required int total,
}) {
  handle.update(
    content: _content(
      NotificationType.info,
      tr(AppL10n.notifyOrganizing),
      tr(
        AppL10n.notifyOrganizeProgress,
        namedArgs: <String, String>{'count': '$done', 'total': '$total'},
      ),
      loading: true,
    ),
  );
}

void finishOrganizeNotification(
  NotificationHandle handle, {
  required int total,
  required int moved,
  required List<RenameFailure> failures,
}) {
  if (failures.isEmpty) {
    updateNotification(
      handle,
      NotificationType.success,
      tr(AppL10n.notifyOrganizeSuccess),
      tr(
        AppL10n.notifyOrganizeSuccessNum,
        namedArgs: <String, String>{'count': '$moved'},
      ),
    );
    return;
  }
  final RenameFailure first = failures.first;
  updateNotification(
    handle,
    NotificationType.error,
    tr(AppL10n.notifyOrganizeError),
    '${tr(AppL10n.notifyOrganizeErrorNum, namedArgs: <String, String>{'total': '$total', 'count': '${failures.length}'})}\n${first.original}: ${first.message}',
  );
}

/// 配置不全（目标文件夹 / 组文件夹 / 类型文件夹为空）时的一条错误。
void showOrganizeConfigNotification(String message) {
  showErrorNotification(tr(AppL10n.notifyOrganizeError), message);
}

void showOrganizeNothingNotification() {
  showInfoNotification(tr(AppL10n.notifyOrganizeNothing), '');
}

/* ------------------------------ 删除 ------------------------------ */

void showDeleteNotification(String message) {
  showSuccessNotification(tr(AppL10n.notifyDeleteSuccess), message);
}

void showDeleteErrorNotification(String message) {
  showErrorNotification(tr(AppL10n.notifyDeleteError), message);
}

/* ------------------------------ 视图模式 ------------------------------ */

/// 切到网格视图时移除了多少条 grid 显示不了的文件。
///
/// 一条都没移除就什么都不弹：用户只是切视图，没必要每次都报「移除 0 个」。
void showFilterNotification(int count) {
  if (count <= 0) return;
  showSuccessNotification(
    tr(AppL10n.notifyViewFilter),
    tr(
      AppL10n.notifyViewFilterNum,
      namedArgs: <String, String>{'count': '$count'},
    ),
  );
}

/* ------------------------------ 影视模式 ------------------------------ */

/// 进影视模式时移除了多少条非视频文件（影视只处理视频）。
void showTVFilterNotification(int count) {
  if (count <= 0) return;
  showSuccessNotification(
    tr(AppL10n.notifyTVFilter),
    tr(AppL10n.notifyTVFilterNum, namedArgs: <String, String>{'count': '$count'}),
  );
}

/// CSV 改名被「影视模式 / 修改文件日期」顶掉了。
///
/// 必须明说一句：映射表是用户上传的，清掉之前没有任何确认步骤，静默丢掉
/// 会让人以为下次切回来还能接着用。
void showCSVExitNotification() {
  showInfoNotification(tr(AppL10n.notifyCSVExit), tr(AppL10n.notifyCSVExitInfo));
}

/* ------------------------------ 重命名 ------------------------------ */

/// 重命名通知固定用这个 id：连点两下 / 上一批还没收尾时不会叠出两张卡片。
const String _renameId = 'rename';

String _renameProgress(int done, int total) => tr(
  AppL10n.notifyRenameProgress,
  namedArgs: <String, String>{'count': '$done', 'total': '$total'},
);

/// 开始重命名（[isUndo] 为 true 时是撤销）：一张「进行中」卡片。
NotificationHandle showRenameNotification({
  required bool isUndo,
  required int total,
}) => showLoadingNotification(
  tr(isUndo ? AppL10n.notifyUndoing : AppL10n.notifyRenaming),
  _renameProgress(0, total),
  id: _renameId,
);

/// 推进度：`已处理 M / 总数`。
void updateRenameProgress(
  NotificationHandle handle, {
  required bool isUndo,
  required int done,
  required int total,
}) {
  updateLoadingNotification(
    handle,
    tr(isUndo ? AppL10n.notifyUndoing : AppL10n.notifyRenaming),
    _renameProgress(done, total),
  );
}

/// 收尾：全成功给成功提示，有失败给失败提示并带上第一条原因。
void finishRenameNotification(
  NotificationHandle handle, {
  required bool isUndo,
  required int total,
  required List<RenameFailure> failures,
}) {
  if (failures.isEmpty) {
    updateNotification(
      handle,
      NotificationType.success,
      tr(isUndo ? AppL10n.notifyUndoSuccess : AppL10n.notifyRenameSuccess),
      tr(
        isUndo ? AppL10n.notifyUndoSuccessNum : AppL10n.notifyRenameSuccessNum,
        namedArgs: <String, String>{'count': '$total'},
      ),
    );
    return;
  }
  final RenameFailure first = failures.first;
  updateNotification(
    handle,
    NotificationType.error,
    tr(isUndo ? AppL10n.notifyUndoError : AppL10n.notifyRenameError),
    // 具体原因只带第一条：通知是一张卡片，多几条就没地方看了。
    '${tr(isUndo ? AppL10n.notifyUndoErrorNum : AppL10n.notifyRenameErrorNum, namedArgs: <String, String>{'total': '$total', 'count': '${failures.length}'})}\n${first.original}: ${first.message}',
  );
}

/// 没得改 / 没得撤：一条蓝色提示。
void showRenameNothingNotification({required bool isUndo}) {
  showInfoNotification(
    tr(isUndo ? AppL10n.notifyUndoNothing : AppL10n.notifyRenameNothing),
    '',
  );
}

/* ------------------------------ CSV ------------------------------ */

/// 整理模式下不允许上传 CSV（对齐旧项目的拦截）。
void showCSVWarningNotification() {
  showInfoNotification(tr(AppL10n.csvWarningTitle), tr(AppL10n.csvWarning));
}

/// CSV 不是「每行两列」的合规格式。
void showCSVDecodeErrorNotification() {
  showErrorNotification(
    tr(AppL10n.csvDecodeErrorTitle),
    tr(AppL10n.csvDecodeError),
  );
}

/// 日志里一行 `原名 <=====> 新名` 都没有。
void showLogDecodeErrorNotification() {
  showErrorNotification(
    tr(AppL10n.csvDecodeErrorTitle),
    tr(AppL10n.logDecodeError),
  );
}

/* ------------------------------ 修改文件日期 ------------------------------ */

/// 日期修改固定一个 id：连点两下不会叠出两张卡片。
NotificationHandle showDateModifyNotification({required int total}) =>
    showLoadingNotification(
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
  updateLoadingNotification(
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
  if (failures.isEmpty) {
    updateNotification(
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
  updateNotification(
    handle,
    NotificationType.error,
    tr(AppL10n.notifyDateError),
    '${tr(AppL10n.notifyDateErrorNum, namedArgs: <String, String>{'total': '$total', 'count': '${failures.length}'})}\n${first.original}: ${first.message}',
  );
}
