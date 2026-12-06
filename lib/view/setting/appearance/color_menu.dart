import 'package:flutter_color_picker/flutter_color_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'package:once_power/config/theme/theme.dart';
import 'package:once_power/constant/color.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/model/appearance.dart';
import 'package:once_power/widget/setting/color.dart';
import 'package:once_power/widget/setting/menu.dart';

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
Color primaryFor(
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

/// 一行颜色：预设色块 + 自定义取色。
///
/// [seed] 是当前模式下已存的值，[onChanged] 负责写回对应 provider
/// （provider 内部已经做了持久化，这里不用再动 Storage）。
/// 主题色行画的是派生后的 primary，其余行直接画颜色本身。
class ThemeColorMenu extends StatelessWidget {
  const ThemeColorMenu({
    required this.label,
    required this.seed,
    required this.brightness,
    required this.appearance,
    required this.onChanged,
    this.seeds = AppColors.themeSeeds,
    this.isBackground = false,
    super.key,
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
                    : primaryFor(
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
