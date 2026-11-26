import 'package:flutter_color_picker/flutter_color_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/config/theme/theme.dart';
import 'package:once_power/constant/color.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/enmu/app.dart';
import 'package:once_power/model/appearance.dart';
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/provider/value.dart';
import 'package:once_power/widget/base/text.dart';
import 'package:once_power/widget/setting/card.dart';
import 'package:once_power/widget/setting/color.dart';
import 'package:once_power/widget/setting/menu.dart';
import 'package:once_power/widget/setting/theme_card.dart';

const List<Color> _pickerWheelColors = [
  Color(0xFFFF4D4F),
  Color(0xFFFA8C16),
  Color(0xFFFADB14),
  Color(0xFFA0D911),
  Color(0xFF52C41A),
  Color(0xFF13C2C2),
  Color(0xFF1677FF),
  Color(0xFF2F54EB),
  Color(0xFF722ED1),
  Color(0xFFEB2F96),
  Color(0xFFFF4D4F),
];

/// 给定明暗与种子，算实际生效的 primary。
///
/// 色块要预览「真正生效的 primary」，不能只画种子色：深色下种子跟表面
/// 对比度不够时 ThemeConfig 会回落到 fromSeed 的 tone 80。
Color _primaryFor(
  AppearanceSettings appearance,
  Color seed,
  Brightness brightness,
) => ThemeConfig.colorScheme(
  seed,
  brightness,
  background: appearance.backgroundFor(brightness),
  componentSurface: appearance.componentSurfaceFor(brightness),
  containerSurface: appearance.containerSurfaceFor(brightness),
  icon: appearance.iconFor(brightness),
  outline: appearance.outlineFor(brightness),
  syncBackground: appearance.syncFor(brightness),
).scheme.primary;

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
          _primaryFor(appearance, appearance.lightSeedColor, Brightness.light),
          _primaryFor(appearance, appearance.darkSeedColor, Brightness.dark),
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
      _ThemeColorMenu(
        label: context.tr(AppL10n.color),
        seed: dark ? a.darkSeed : a.lightSeed,
        brightness: brightness,
        appearance: a,
        onChanged: dark
            ? ref.read(darkThemeColorProvider.notifier).update
            : ref.read(lightThemeColorProvider.notifier).update,
      ),
      _ThemeColorMenu(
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
      _ThemeColorMenu(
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
      _ThemeColorMenu(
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
      _ThemeColorMenu(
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
      _ThemeColorMenu(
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

/// 一行颜色：预设色块 + 自定义取色。
///
/// [seed] 是当前模式下已存的值，[onChanged] 负责写回对应 provider
/// （provider 内部已经做了持久化，这里不用再动 Storage）。
/// 主题色行画的是派生后的 primary，其余行直接画颜色本身。
class _ThemeColorMenu extends StatelessWidget {
  const _ThemeColorMenu({
    required this.label,
    required this.seed,
    required this.brightness,
    required this.appearance,
    required this.onChanged,
    this.seeds = AppColors.themeSeeds,
    this.isBackground = false,
  });

  final String label;
  final int seed;
  final Brightness brightness;
  final ValueChanged<int> onChanged;
  final List<int> seeds;
  final bool isBackground;

  /// 主题色预览按当前设置实际生效的颜色计算，故需要整份快照。
  final AppearanceSettings appearance;

  /// 不是预设色就说明是自定义色，取色按钮要显示为选中。
  bool get _isCustom => !seeds.contains(seed);

  @override
  Widget build(BuildContext context) {
    return SettingMenu(
      label: label,
      action: Flexible(
        child: Wrap(
          spacing: AppNumber.spaceMedium,
          runSpacing: AppNumber.spaceMedium,
          alignment: WrapAlignment.end,
          children: [
            ...seeds.map(
              (int color) => ColorItem(
                // 主题色画实际生效的 primary；其他颜色画颜色本身。
                color: isBackground
                    ? color
                    : _primaryFor(
                        appearance,
                        Color(color),
                        brightness,
                      ).toARGB32(),
                isSelected: seed == color,
                onTap: () => onChanged(color),
              ),
            ),
            Builder(
              builder: (buttonContext) => ColorItem(
                colors: _pickerWheelColors,
                isSelected: _isCustom,
                onTap: () {
                  showColorPicker(
                    buttonContext,
                    color: Color(seed),
                    hexFormat: ColorHexFormat.flutterArgb,
                    align: ColorPickerAlign.end,
                    onChangeEnd: onChanged,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
