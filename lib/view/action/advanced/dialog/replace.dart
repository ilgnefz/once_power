import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/enmu/advance.dart';
import 'package:once_power/enmu/replace.dart';
import 'package:once_power/model/advance.dart';
import 'package:once_power/widget/action/mode_switch.dart';

import 'complete.dart';
import 'frame.dart';
import 'match_part.dart';
import 'replace_convert.dart';
import 'replace_content_position.dart';
import 'replace_format.dart';
import 'replace_inserter.dart';
import 'replace_swap.dart';
import 'replace_input.dart';

class ReplaceDialog extends ConsumerStatefulWidget {
  const ReplaceDialog({super.key, this.menu});

  /// 编辑已有菜单时传入，弹窗预填它的内容。
  final AdvanceMenuReplace? menu;

  @override
  ConsumerState<ReplaceDialog> createState() => _ReplaceDialogState();
}

class _ReplaceDialogState extends ConsumerState<ReplaceDialog> {
  String match = '', modify = '', swapSeparator = '', word = '';
  String group = advanceAllGroup;
  int number = 1, font = 1, behind = 1, start = 1, digit = 1, swapIndex = 1;
  bool regex = false, extension = false, swapAll = false;
  ReplaceMode mode = .enter;
  MatchContent content = .number;
  MatchPosition position = .self;
  FillPosition fillPosition = .front;
  ConvertType convertType = .uppercase;
  SwapType swapType = .reverse;
  bool checked = true;

  @override
  void initState() {
    super.initState();
    final AdvanceMenuReplace? menu = widget.menu;
    if (menu == null) return;
    checked = menu.checked;
    group = menu.group;
    mode = menu.mode;
    match = menu.matchText;
    modify = menu.modifyText;
    regex = menu.useRegex;
    extension = menu.matchExtension;
    start = menu.start;
    digit = menu.length;
    content = menu.match.content;
    number = menu.match.contentIndex;
    position = menu.match.position;
    font = menu.match.frontIndex;
    behind = menu.match.behindIndex;
    fillPosition = menu.fillPosition;
    convertType = menu.convertType;
    swapType = menu.swap.type;
    swapIndex = menu.swap.index;
    swapSeparator = menu.swap.separator;
    swapAll = menu.swap.all;
    word = menu.wordSpacing;
  }

  void _complete({required bool exit}) {
    completeAdvanceMenu(
      ref,
      previous: widget.menu?.id,
      build: (String id) => AdvanceMenuReplace(
        id: id,
        checked: checked,
        group: group,
        mode: mode,
        // 固定两项：`[匹配, 修改]`。
        value: <String>[match, modify],
        useRegex: regex,
        matchExtension: extension,
        start: start,
        length: digit,
        match: AdvanceMatch(
          content: content,
          contentIndex: number,
          position: position,
          frontIndex: font,
          behindIndex: behind,
        ),
        fillPosition: fillPosition,
        convertType: convertType,
        swap: AdvanceSwap(
          type: swapType,
          index: swapIndex,
          separator: swapSeparator,
          all: swapAll,
        ),
        wordSpacing: word,
      ),
    );
    if (exit) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    return AdvanceDialogFrame(
      footerSpacing: AppNumber.space,
      group: group,
      showComplete: widget.menu == null,
      onComplete: () => _complete(exit: false),
      onCompleteExit: () => _complete(exit: true),
      onGroupChange: (value) => setState(() => group = value),
      child: Column(
        children: [
          Wrap(
            alignment: .center,
            spacing: AppNumber.space,
            children: ReplaceMode.values.map((e) {
              return ModeSwitchItem(
                selected: mode == e,
                label: e.label,
                onTap: () => setState(() => mode = e),
              );
            }).toList(),
          ),
          const SizedBox(height: AppNumber.spaceMedium),
          ReplaceInputGroup(
            selected: mode.isEnter || mode.isFormat,
            format: mode.isFormat,
            match: match,
            onMatchChanged: (value) {
              match = value;
              if (!mode.isFormat) mode = .enter;
              setState(() {});
            },
            regex: regex,
            onRegexPressed: () {
              regex = !regex;
              mode = .enter;
              setState(() {});
            },
            modify: modify,
            onModifyChanged: (value) {
              modify = value;
              if (!mode.isFormat) mode = .enter;
              setState(() {});
            },
            extension: extension,
            onExtensionPressed: () {
              extension = !extension;
              mode = .enter;
              setState(() {});
            },
          ),
          const SizedBox(height: AppNumber.spaceMedium),
          ReplaceContentPositionGroup(
            selected: mode.isEnter,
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
          ReplaceFormatGroup(
            selected: mode.isFormat,
            fillPosition: fillPosition,
            onPositionChanged: (value) {
              fillPosition = value;
              mode = .format;
              setState(() {});
            },
          ),
          const SizedBox(height: AppNumber.spaceMedium),
          ReplaceConvertGroup(
            selected: mode.isConvert,
            type: convertType,
            onConvertChanged: (value) {
              convertType = value;
              mode = .convert;
              setState(() {});
            },
          ),
          const SizedBox(height: AppNumber.spaceMedium),
          ReplaceSwapGroup(
            selected: mode.isSwap,
            type: swapType,
            onTypeChanged: (value) {
              swapType = value;
              mode = .swap;
              setState(() {});
            },
            index: swapIndex,
            onIndexChanged: (value) {
              swapIndex = value;
              // 序号、分隔符、全部都是「自定义」那一行的参数。
              swapType = .custom;
              mode = .swap;
              setState(() {});
            },
            separator: swapSeparator,
            onSeparatorChanged: (value) {
              swapSeparator = value;
              swapType = .custom;
              mode = .swap;
              setState(() {});
            },
            all: swapAll,
            onAllChanged: (value) {
              swapAll = value;
              swapType = .custom;
              mode = .swap;
              setState(() {});
            },
          ),
          const SizedBox(height: AppNumber.spaceMedium),
          ReplaceInserterGroup(
            selected: mode.isInserter,
            inserter: word,
            onInserterChanged: (value) {
              word = value;
              mode = .inserter;
              setState(() {});
            },
          ),
        ],
      ),
    );
  }
}
