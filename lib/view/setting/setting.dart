import 'package:flutter_side_anchor_nav/flutter_side_anchor_nav.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/enmu/app.dart';
import 'package:once_power/widget/base/dialog.dart';

class SettingView extends StatefulWidget {
  const SettingView({super.key, this.tab});

  /// 打开时默认选中哪一页；不传就是第一项（规则）。
  final SettingType? tab;

  @override
  State<SettingView> createState() => _SettingViewState();
}

class _SettingViewState extends State<SettingView> {
  late final SideTabController _controller = SideTabController(
    initialIndex: widget.tab?.index ?? 0,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ThemeData theme = Theme.of(context);
    return BaseDialog(
      minWidth: AppNumber.settingDialog,
      maxWidth: MediaQuery.of(context).size.width * .6,
      child: SideAnchorNav(
        controller: _controller,
        views: SettingType.values
            .map((e) => SideTabView(label: e.label, child: e.view))
            .toList(),
        style: SideTabStyle(
          showIndicator: false,
          labelStyle: theme.textTheme.bodyMedium,
          selectedColor: theme.colorScheme.primary,
          selectedTextColor: Colors.white,
          tabMouseCursor: SystemMouseCursors.click,
          tabBarWidth: AppNumber.settingTab,
          tabHeight: AppNumber.topHeight,
          tabRadius: AppNumber.radius,
          tabBarBackground: theme.scaffoldBackgroundColor,
          tabBarDivider: BorderSide.none,
          tabGap: 0.0,
          tabBarPadding: .all(AppNumber.padding),
          contentPadding: .only(
            left: AppNumber.padding,
            right: AppNumber.padding + AppNumber.paddingMedium,
          ),
        ),
      ),
    );
  }
}
