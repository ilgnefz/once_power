import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/enmu/tv.dart';
import 'package:once_power/widget/base/tab_bar.dart';

import 'list.dart';
import 'rule/view.dart';

/// 影视模式的「列表 / 规则」两个页签，和 `ActionView` 顶部那排页签同一套做法：
/// 自己拿 [TabController]，页签高度用 `AppNumber.topHeight`，标签走 l10n。
///
/// 之前用 `DefaultTabController` + 写死的中文标签，高度是 32（少 4px），英文
/// 界面下还露着「列表 / 规则」。页签只在影视面板里活着，没有外部入口改它，
/// 所以不需要像 `ActionView` 那样再接一个 provider 来同步选中项。
class TVTab extends StatefulWidget {
  const TVTab({super.key});

  @override
  State<TVTab> createState() => _TVTabState();
}

class _TVTabState extends State<TVTab> with SingleTickerProviderStateMixin {
  late final TabController _tab = TabController(
    length: TVTabType.values.length,
    vsync: this,
  );

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 只登记语言依赖：切语言时标签要跟着换，`tr()` 读的是全局 locale。
    Localizations.localeOf(context);
    return Column(
      children: [
        SizedBox(
          height: AppNumber.topHeight,
          // 传 controller：点击、拖动 TabBarView 都改同一个 index，指示器
          // 的动画和页面切换才是一路的。
          child: EasyTabBar(
            controller: _tab,
            // 指示条长度由 EasyTabBar 按页签宽度反算，两个页签和 action 的
            // 四个页签下一样长，这里不用再单独调。
            labels: [for (final TVTabType tab in TVTabType.values) tab.label],
            onTap: (_) {},
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tab,
            children: const [TVList(), TVRule()],
          ),
        ),
      ],
    );
  }
}
