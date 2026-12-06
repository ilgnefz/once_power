import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/color.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/enmu/app.dart';
import 'package:once_power/model/appearance.dart';
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/provider/value.dart';
import 'package:once_power/view/setting/appearance/color_menu.dart';
import 'package:once_power/widget/base/text.dart';
import 'package:once_power/widget/setting/card.dart';
import 'package:once_power/widget/setting/menu.dart';
import 'package:once_power/widget/setting/theme_card.dart';

class AppearanceView extends ConsumerStatefulWidget {
  const AppearanceView({super.key});

  @override
  ConsumerState<AppearanceView> createState() => _ThemeViewState();
}

class _ThemeViewState extends ConsumerState<AppearanceView> {
  @override
  Widget build(BuildContext context) {
    final AppearanceSettings appearance = ref.watch(appearanceProvider);
    return SettingCard(
      title: context.tr(AppL10n.appearance),
      children: [
        _themeGrid(
          appearance,
          primaryFor(appearance, appearance.lightSeedColor, Brightness.light),
          primaryFor(appearance, appearance.darkSeedColor, Brightness.dark),
        ),
        ..._modeSettings(appearance, Brightness.light),
        ..._modeSettings(appearance, Brightness.dark),
      ],
    );
  }

  /// 顶部主题卡网格（跟随系统卡 + 浅色 / 深色卡）。
  Widget _themeGrid(
    AppearanceSettings appearance,
    Color lightPrimary,
    Color darkPrimary,
  ) {
    return GridView(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: AppNumber.spaceMedium,
        childAspectRatio: 3 / 2,
      ),
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      children: ThemeType.values.map((e) {
        final bool selected = appearance.theme == e;
        final double width = selected ? 2.0 : 1.0;
        if (e.isSystem) {
          return SystemThemeCard(
            lightBorder: selected ? lightPrimary : AppColors.outline,
            darkBorder: selected ? darkPrimary : AppColors.darkOutline,
            borderWidth: width,
            lightPrimary: lightPrimary,
            darkPrimary: darkPrimary,
            lightBackground: appearance.lightBackgroundColor,
            darkBackground: appearance.darkBackgroundColor,
          );
        }
        return ThemeCard(
          type: e,
          border: selected
              ? Theme.of(context).colorScheme.primary
              : e.isDark
              ? AppColors.darkOutline
              : AppColors.outline,
          borderWidth: width,
          lightPrimary: lightPrimary,
          darkPrimary: darkPrimary,
          lightBackground: appearance.lightBackgroundColor,
          darkBackground: appearance.darkBackgroundColor,
        );
      }).toList(),
    );
  }

  /// 一个明暗模式下的全部设置行：标题 + 6 行颜色 + 2 个开关。
  /// 明暗只有取值和 provider 不同，统一在这里按 [brightness] 选择。
  List<Widget> _modeSettings(AppearanceSettings a, Brightness brightness) {
    final bool dark = brightness == Brightness.dark;
    return [
      BaseText(
        context.tr(dark ? AppL10n.dark : AppL10n.light),
        style: Theme.of(context).textTheme.titleSmall,
      ),
      ThemeColorMenu(
        label: context.tr(AppL10n.color),
        seed: dark ? a.darkSeed : a.lightSeed,
        brightness: brightness,
        appearance: a,
        onChanged: dark
            ? ref.read(darkThemeColorProvider.notifier).update
            : ref.read(lightThemeColorProvider.notifier).update,
      ),
      ThemeColorMenu(
        label: context.tr(AppL10n.background),
        seed: dark ? a.darkBackground : a.lightBackground,
        seeds: dark ? AppColors.darkBackgroundSeeds : AppColors.backgroundSeeds,
        isBackground: true,
        brightness: brightness,
        appearance: a,
        onChanged: dark
            ? ref.read(darkBackgroundColorProvider.notifier).update
            : ref.read(lightBackgroundColorProvider.notifier).update,
      ),
      ThemeColorMenu(
        label: context.tr(AppL10n.controlSurface),
        seed: dark ? a.darkComponentSurface : a.lightComponentSurface,
        seeds: [dark ? AppColors.darkControlSurface : AppColors.controlSurface]
            .map((c) => c.toARGB32())
            .toList(),
        isBackground: true,
        brightness: brightness,
        appearance: a,
        onChanged: dark
            ? ref.read(darkComponentSurfaceColorProvider.notifier).update
            : ref.read(lightComponentSurfaceColorProvider.notifier).update,
      ),
      ThemeColorMenu(
        label: context.tr(AppL10n.containerSurface),
        seed: dark ? a.darkContainerSurface : a.lightContainerSurface,
        seeds: [
          dark ? AppColors.darkContainerSurface : AppColors.containerSurface,
        ].map((c) => c.toARGB32()).toList(),
        isBackground: true,
        brightness: brightness,
        appearance: a,
        onChanged: dark
            ? ref.read(darkContainerSurfaceColorProvider.notifier).update
            : ref.read(lightContainerSurfaceColorProvider.notifier).update,
      ),
      ThemeColorMenu(
        label: context.tr(AppL10n.icon),
        seed: dark ? a.darkIcon : a.lightIcon,
        seeds: [dark ? AppColors.darkIcon : AppColors.icon]
            .map((c) => c.toARGB32())
            .toList(),
        isBackground: true,
        brightness: brightness,
        appearance: a,
        onChanged: dark
            ? ref.read(darkIconColorProvider.notifier).update
            : ref.read(lightIconColorProvider.notifier).update,
      ),
      ThemeColorMenu(
        label: context.tr(AppL10n.outline),
        seed: dark ? a.darkOutline : a.lightOutline,
        seeds: [dark ? AppColors.darkOutline : AppColors.outline]
            .map((c) => c.toARGB32())
            .toList(),
        isBackground: true,
        brightness: brightness,
        appearance: a,
        onChanged: dark
            ? ref.read(darkOutlineColorProvider.notifier).update
            : ref.read(lightOutlineColorProvider.notifier).update,
      ),
      SettingMenu.toggle(
        label: context.tr(AppL10n.sync),
        value: dark ? a.darkSync : a.lightSync,
        onChanged: (_) => dark
            ? ref.read(isDarkSyncProvider.notifier).toggle()
            : ref.read(isLightSyncProvider.notifier).toggle(),
      ),
      SettingMenu.toggle(
        label: context.tr(AppL10n.divider),
        value: dark ? a.darkTransparent : a.lightTransparent,
        onChanged: (_) => dark
            ? ref.read(isDarkTransparentProvider.notifier).toggle()
            : ref.read(isLightTransparentProvider.notifier).toggle(),
      ),
    ];
  }
}
