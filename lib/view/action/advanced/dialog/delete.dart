import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/enmu/advance.dart';
import 'package:once_power/enmu/delete.dart';
import 'package:once_power/enmu/file.dart';
import 'package:once_power/model/advance.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:once_power/widget/action/mode_switch.dart';

import 'complete.dart';
import 'delete_extension.dart';
import 'delete_input.dart';
import 'delete_type.dart';
import 'frame.dart';
import 'match_part.dart';

class DeleteDialog extends ConsumerStatefulWidget {
  const DeleteDialog({super.key, this.menu});

  /// 编辑已有菜单时传入，弹窗预填它的内容。
  final AdvanceMenuDelete? menu;

  @override
  ConsumerState<DeleteDialog> createState() => _DeleteDialogState();
}

class _DeleteDialogState extends ConsumerState<DeleteDialog>
    with AutomaticKeepAliveClientMixin {
  String match = '', extension = '';
  String group = advanceAllGroup;
  bool regex = false;
  DeleteMode mode = .enter;
  MatchContent content = .number;
  MatchPosition position = .self;
  int number = 1, font = 1, behind = 1, start = 1, digit = 1;
  List<DeleteType> deleteTypes = [];
  DeleteExtensionType extensionType = .all;
  FileType fileType = .image;
  bool checked = true;

  /// 上一次「确认」写进列表的菜单 id，用来把重复确认变成「改这一条」。
  String? menuId;

  @override
  void initState() {
    super.initState();
    final AdvanceMenuDelete? menu = widget.menu;
    if (menu == null) return;
    menuId = menu.id;
    checked = menu.checked;
    group = menu.group;
    mode = menu.mode;
    match = menu.value;
    regex = menu.useRegex;
    start = menu.start;
    digit = menu.length;
    content = menu.match.content;
    number = menu.match.contentIndex;
    position = menu.match.position;
    font = menu.match.frontIndex;
    behind = menu.match.behindIndex;
    deleteTypes = menu.deleteTypes.toList();
    extensionType = menu.extensionType;
    fileType = menu.fileType;
    extension = menu.extension;
  }

  void _complete({required bool exit}) {
    menuId = completeAdvanceMenu(
      ref,
      previous: menuId,
      build: (String id) => AdvanceMenuDelete(
        id: id,
        checked: checked,
        group: group,
        mode: mode,
        value: match,
        useRegex: regex,
        start: start,
        length: digit,
        match: AdvanceMatch(
          content: content,
          contentIndex: number,
          position: position,
          frontIndex: font,
          behindIndex: behind,
        ),
        deleteTypes: Set<DeleteType>.of(deleteTypes),
        extensionType: extensionType,
        fileType: fileType,
        extension: extension,
      ),
    );
    if (exit) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    Localizations.localeOf(context);
    return AdvanceDialogFrame(
      group: group,
      onComplete: () => _complete(exit: false),
      onCompleteExit: () => _complete(exit: true),
      onGroupChange: (value) => setState(() => group = value),
      child: Column(
        children: [
          Wrap(
            alignment: .center,
            spacing: AppNumber.space,
            children: DeleteMode.values.map((e) {
              return ModeSwitchItem(
                selected: mode == e,
                label: e.label,
                onTap: () => setState(() => mode = e),
              );
            }).toList(),
          ),
          const SizedBox(height: AppNumber.spaceMedium),
          DeleteInputGroup(
            selected: mode.isEnter,
            match: match,
            onMatchChanged: (value) {
              match = value;
              mode = .enter;
              setState(() {});
            },
            regex: regex,
            onRegexPressed: () {
              regex = !regex;
              mode = .enter;
              setState(() {});
            },
            content: content,
            onContentChanged: (value) {
              content = value;
              mode = .enter;
              setState(() {});
            },
            number: number,
            onNumberChanged: (value) {
              number = value;
              // 数字是「第 n 个」那一行的，改了值就等于选了那一项。
              content = .number;
              mode = .enter;
              setState(() {});
            },
            position: position,
            onPositionChanged: (value) {
              position = value;
              mode = .enter;
              setState(() {});
            },
            front: font,
            onFrontChanged: (value) {
              font = value;
              position = .front;
              mode = .enter;
              setState(() {});
            },
            behind: behind,
            onBehindChanged: (value) {
              behind = value;
              position = .behind;
              mode = .enter;
              setState(() {});
            },
          ),
          const SizedBox(height: AppNumber.spaceMedium),
          MatchPartGroup(
            selected: mode.isPart,
            start: start,
            digit: digit,
            onStartChanged: (value) {
              start = value;
              mode = .part;
              setState(() {});
            },
            onDigitChanged: (value) {
              digit = value;
              mode = .part;
              setState(() {});
            },
          ),
          const SizedBox(height: AppNumber.spaceMedium),
          DeleteTypeGroup(
            selected: mode.isType,
            deleteTypes: deleteTypes,
            onChanged: (value) => setState(() {
              deleteTypes.contains(value)
                  ? deleteTypes.remove(value)
                  : deleteTypes.add(value);
              mode = .type;
            }),
            onAllChanged: (value) => setState(() {
              deleteTypes = value
                  ? Set<DeleteType>.from(DeleteType.values).toList()
                  : [];
              mode = .type;
            }),
          ),
          DeleteExtensionGroup(
            selected: mode.isExtension,
            extensionType: extensionType,
            onExtensionTypeChanged: (value) {
              extensionType = value;
              mode = .extension;
              setState(() {});
            },
            fileType: fileType,
            onFileTypeChanged: (value) {
              fileType = value;
              // 下拉框挂在「按类型」那一行，换了类型就是选了那一项。
              extensionType = .type;
              mode = .extension;
              setState(() {});
            },
            enter: extension,
            onEnterChanged: (value) {
              extension = value;
              extensionType = .input;
              mode = .extension;
              setState(() {});
            },
          ),
        ],
      ),
    );
  }

  @override
  bool get wantKeepAlive => true;
}
