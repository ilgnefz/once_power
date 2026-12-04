import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';

/// 空态：这里只列影视，没有可查的片名时说明一下，并指出改类型的入口。
///
/// 出现空态有两种情况：还没拖入视频，或者视频全被判成了「其他视频」（这类
/// 没有片名，在侧边栏不列）。两种都靠内容区标题旁的编辑按钮把类型改对。
class Empty extends StatelessWidget {
  const Empty({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const .symmetric(
        horizontal: AppNumber.padding,
        vertical: AppNumber.padding,
      ),
      child: Center(
        child: Column(
          spacing: AppNumber.spaceSmall,
          mainAxisAlignment: .center,
          children: [
            // Icon(Icons.movie_outlined, size: 24.0, color: theme.hintColor),
            Text(
              context.tr(AppL10n.tvEmptyTitle),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            Text(
              context.tr(AppL10n.tvEmptyBody),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.hintColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
