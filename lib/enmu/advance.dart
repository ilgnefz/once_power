import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';

/// 高级菜单的三类操作，菜单条目的顺序就是执行顺序。
enum AdvanceType { delete, add, replace }

extension AdvanceTypeExtension on AdvanceType {
  String get label {
    switch (this) {
      case AdvanceType.delete:
        return tr(AppL10n.deleteAction);
      case AdvanceType.add:
        return tr(AppL10n.addAction);
      case AdvanceType.replace:
        return tr(AppL10n.replaceAction);
    }
  }

  /// 菜单标题：新建这种菜单时弹窗的标题。
  String get title {
    switch (this) {
      case AdvanceType.delete:
        return tr(AppL10n.deleteMenu);
      case AdvanceType.add:
        return tr(AppL10n.addMenu);
      case AdvanceType.replace:
        return tr(AppL10n.replaceMenu);
    }
  }

  /// 条目开头的动词色：删红、增绿、改蓝。
  Color get color {
    switch (this) {
      case AdvanceType.delete:
        return Colors.red;
      case AdvanceType.add:
        return Colors.green;
      case AdvanceType.replace:
        return Colors.blue;
    }
  }

  bool get isDelete => this == AdvanceType.delete;
  bool get isAdd => this == AdvanceType.add;
  bool get isReplace => this == AdvanceType.replace;
}

enum MatchContent { number, last, all }

extension MatchContentExtension on MatchContent {
  String get label {
    switch (this) {
      case MatchContent.number:
        return tr(AppL10n.ordinal);
      case MatchContent.last:
        return tr(AppL10n.last);
      case MatchContent.all:
        return tr(AppL10n.all);
    }
  }

  bool get isNumber => this == MatchContent.number;
  bool get isLast => this == MatchContent.last;
  bool get isAll => this == MatchContent.all;
}

enum MatchPosition { self, front, behind }

extension MatchLocationExtension on MatchPosition {
  String get label {
    switch (this) {
      case MatchPosition.self:
        return tr(AppL10n.advanceSelf);
      case MatchPosition.front:
        return tr(AppL10n.advanceFront);
      case MatchPosition.behind:
        return tr(AppL10n.advanceBehind);
    }
  }

  bool get isSelf => this == MatchPosition.self;
  bool get isFront => this == MatchPosition.front;
  bool get isBehind => this == MatchPosition.behind;
}
