import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/model/tv_info.dart';
import 'package:once_power/widget/base/text.dart';

/// 一条候选：左边单选圈，右边片名 + 简介。点哪儿都算选中。
class TVInfoItem extends StatelessWidget {
  const TVInfoItem({
    super.key,
    required this.info,
    required this.selected,
    required this.onTap,
  });

  final TVInfo info;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color color = selected
        ? theme.colorScheme.primary
        : theme.textTheme.bodyMedium?.color ?? theme.colorScheme.onSurface;
    return InkWell(
      mouseCursor: SystemMouseCursors.click,
      onTap: onTap,
      child: Padding(
        padding: const .symmetric(
          horizontal: AppNumber.paddingSmall,
          vertical: 6,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppNumber.spaceSmall,
          children: [
            Padding(
              padding: const .only(top: 1),
              child: Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 16,
                color: selected ? color : theme.hintColor,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  BaseText(
                    info.label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: color,
                      fontSize: 13,
                    ),
                  ),
                  if (info.overview != null && info.overview!.isNotEmpty)
                    BaseText(
                      info.overview!,
                      maxLines: 2,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.hintColor,
                        fontSize: 11,
                      ),
                    )
                  else if (info.originalTitle != null &&
                      info.originalTitle!.isNotEmpty &&
                      info.originalTitle != info.title)
                    Text(
                      info.originalTitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.hintColor,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
