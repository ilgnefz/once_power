import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_calendar/flutter_calendar.dart'
    show CalendarPlacement, showCalendarDatePicker;
import 'package:flutter_time_picker/flutter_time_picker.dart'
    show TimePickerPlacement, TimePickerStyle, showCompactTimePicker;
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/icon.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:once_power/widget/base/input.dart';

class TimeInput extends StatefulWidget {
  const TimeInput({
    super.key,
    required this.hint,
    required this.value,
    required this.onChanged,
  });

  final String hint;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  State<TimeInput> createState() => _TimeInputState();
}

class _TimeInputState extends State<TimeInput> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value,
  );

  DateTime? get _parsed => DateTime.tryParse(_controller.text.trim());

  @override
  void didUpdateWidget(covariant TimeInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 外部（应用后 / 弹窗）改了值才同步，用户正在敲的内容别抢。
    if (widget.value != oldWidget.value && widget.value != _controller.text) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _commit(DateTime value) {
    final String text = value.toString();
    _controller.text = text;
    widget.onChanged(text);
  }

  Future<void> _pickDate(BuildContext anchor) async {
    final DateTime? current = _parsed;
    final DateTime initial =
        current != null && current.year >= 1970 && current.year <= 2100
        ? current
        : DateTime.now();
    final DateTime? picked = await showCalendarDatePicker(
      anchor,
      selectedDate: initial,
      firstDate: DateTime(1970),
      lastDate: DateTime(2100),
      placement: CalendarPlacement.bottom,
    );
    if (picked == null) return;
    // 只换年月日；时间位保留输入框里已有的值（含 00:00:00 占位符）。
    final DateTime base = current ?? DateTime(0);
    _commit(
      DateTime(
        picked.year,
        picked.month,
        picked.day,
        base.hour,
        base.minute,
        base.second,
        base.millisecond,
        base.microsecond,
      ),
    );
  }

  Future<void> _pickTime(BuildContext anchor) async {
    final DateTime? current = _parsed;
    final TimeOfDay initial = current == null
        ? TimeOfDay.now()
        : TimeOfDay(hour: current.hour, minute: current.minute);
    // 表盘底圆默认取 surfaceContainerHighest@55%，浅色主题下它和 surface 都是
    // 纯白，圆会整个融进面板看不见。改取 onSurface 的低透明度：它和 surface 是
    // 前景/背景关系，明暗两套都拉得开层次，同步背景时也不会撞。
    final Color dialBackground = Theme.of(context).colorScheme.onSurface
        .withValues(alpha: 0.08);
    final TimeOfDay? picked = await showCompactTimePicker(
      anchor,
      initialTime: initial,
      placement: TimePickerPlacement.bottom,
      style: TimePickerStyle(dialBackgroundColor: dialBackground),
    );
    if (picked == null) return;
    // 只换时分；日期位为空时保留 0000-01-01 占位符。
    final DateTime base = current ?? DateTime(0);
    _commit(
      DateTime(base.year, base.month, base.day, picked.hour, picked.minute),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppNumber.padding),
      child: Container(
        height: AppNumber.widgetHeight,
        padding: const EdgeInsets.symmetric(
          horizontal: AppNumber.paddingMedium,
        ),
        decoration: BoxDecoration(
          color: theme.inputDecorationTheme.fillColor,
          borderRadius: BorderRadius.circular(AppNumber.radius),
          border: Border.all(
            color: theme.inputDecorationTheme.outlineBorder!.color,
            width: theme.inputDecorationTheme.outlineBorder!.width,
          ),
        ),
        child: Row(
          spacing: AppNumber.spaceSmall,
          children: [
            Expanded(
              child: BaseInput(
                hintText: widget.hint,
                controller: _controller,
                onChanged: widget.onChanged,
              ),
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _controller,
              builder: (BuildContext _, TextEditingValue value, _) =>
                  value.text.isEmpty
                  ? const SizedBox.shrink()
                  : ClickIcon(
                      icon: Icons.close_rounded,
                      iconSize: 16,
                      size: 24,
                      onPressed: () {
                        _controller.clear();
                        widget.onChanged('');
                      },
                    ),
            ),
            Builder(
              builder: (BuildContext anchor) => ClickIcon(
                tip: context.tr(AppL10n.dateHint),
                icon: Icons.access_time_rounded,
                iconSize: 18,
                size: 24,
                onPressed: () => _pickTime(anchor),
              ),
            ),
            Builder(
              builder: (BuildContext anchor) => ClickIcon(
                tip: context.tr(AppL10n.dateHint),
                svg: AppIcons.today,
                iconSize: 18,
                size: 24,
                onPressed: () => _pickDate(anchor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
