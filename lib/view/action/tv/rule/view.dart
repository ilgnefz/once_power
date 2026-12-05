import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/model/tv_rule.dart';
import 'package:once_power/widget/action/tv_rule_chip.dart';

import 'editor.dart';

/// 影视模式的「规则」页：顶部按组排好的变量标签，下面上下挨着的两个输入框。
///
/// 两个框都是名字模板：上「剧集 / 番剧」、下「电影」，共用同一组变量 ——
/// 电影没有季集，那组标签在电影框聚焦时置灰、点了也不插。
/// 其余标签插进**最后点过的那个框**，所以这里只需要记住「谁现在是活的」。
class TVRule extends StatefulWidget {
  const TVRule({super.key});

  @override
  State<TVRule> createState() => _TVRuleState();
}

class _TVRuleState extends State<TVRule> {
  final GlobalKey<TVTemplateEditorState> _tvKey = GlobalKey();
  final GlobalKey<TVTemplateEditorState> _movieKey = GlobalKey();

  /// 最后聚焦 / 点过的输入框，默认上面那个。
  TVRuleTarget _active = TVRuleTarget.tv;

  void _activate(TVRuleTarget target) {
    // 标签的置灰状态跟着它变，所以要重建。
    if (_active == target) return;
    setState(() => _active = target);
  }

  void _insert(TVNameField field) {
    // 电影没有季集：界面上那组标签已经置灰，这里再挡一次。
    if (_active == TVRuleTarget.movie && field.group == TVNameGroup.episode) {
      return;
    }
    final GlobalKey<TVTemplateEditorState> key = _active == TVRuleTarget.movie
        ? _movieKey
        : _tvKey;
    key.currentState?.insert(field);
  }

  @override
  Widget build(BuildContext context) {
    // 标签文字走 `tr()`（全局 locale），这里登记语言依赖，切语言时整页跟着刷。
    Localizations.localeOf(context);
    final bool movieActive = _active == TVRuleTarget.movie;
    const EdgeInsets padding = EdgeInsets.symmetric(
      horizontal: AppNumber.padding,
      vertical: AppNumber.spaceMedium,
    );

    // 标签在上、两个输入框在下，中间的空档靠 spaceBetween 让出来 —— 直接放
    // `Spacer` 也行，但它要求高度有界：模板一多、行一换，内容就比面板高，
    // Column 立刻报 RenderFlex 溢出。这里套一层可滚动容器，内容超高就滚，
    // 没超高照样把两个输入框贴到底部。
    final Widget content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final TVNameGroup group in TVNameGroup.values)
              TVRuleChipGroup(
                group: group,
                disabled: movieActive && group == TVNameGroup.episode,
                onTap: _insert,
              ),
          ],
        ),
        Column(
          children: [
            TVTemplateEditor(
              key: _tvKey,
              target: TVRuleTarget.tv,
              onActivate: () => _activate(TVRuleTarget.tv),
            ),
            const SizedBox(height: AppNumber.spaceMedium),
            TVTemplateEditor(
              key: _movieKey,
              target: TVRuleTarget.movie,
              onActivate: () => _activate(TVRuleTarget.movie),
            ),
          ],
        ),
      ],
    );

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (!constraints.hasBoundedHeight) {
          return Padding(padding: padding, child: content);
        }
        return SingleChildScrollView(
          padding: padding,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - padding.vertical).clamp(
                0.0,
                double.infinity,
              ),
            ),
            child: content,
          ),
        );
      },
    );
  }
}
