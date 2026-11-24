import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/widget/base/rich_text.dart';

class TipGroup extends StatelessWidget {
  const TipGroup({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle? style = theme.textTheme.bodyMedium?.copyWith(
      color: theme.iconTheme.color,
    );
    final Map<String, TextStyle> marks = {
      'b': TextStyle(color: theme.colorScheme.primary),
    };
    return Padding(
      padding: const .symmetric(horizontal: AppNumber.padding),
      child: Column(
        crossAxisAlignment: .start,
        spacing: AppNumber.spaceSmall,
        children: [
          for (final String key in [AppL10n.tip1, AppL10n.tip2, AppL10n.tip3])
            Text.rich(
              TextSpan(
                children: trSpans(context, key, style: style, marks: marks),
              ),
            ),
        ],
      ),
    );
  }
}
