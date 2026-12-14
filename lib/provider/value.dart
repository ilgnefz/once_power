import 'dart:async';

import 'package:once_power/constant/color.dart';
import 'package:once_power/constant/key.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/enmu/app.dart';
import 'package:once_power/enmu/match.dart';
import 'package:once_power/model/appearance.dart';
import 'package:once_power/service/storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'switch.dart';
import 'toggle.dart';

part 'value.g.dart';

@riverpod
class SelectedReplaceType extends _$SelectedReplaceType {
  @override
  Set<ReplaceType> build() => StorageService.getEnumSet(
    AppKeys.matchType,
    ReplaceType.values,
    fallback: {ReplaceType.match},
  );
  void update(ReplaceType type) {
    if (state.contains(type)) {
      if (state.length == 1) return;
      state = state.where((e) => e != type).toSet();
    } else {
      if (state.length == 1) {
        state = type == ReplaceType.match || state.contains(ReplaceType.match)
            ? {...state, type}
            : {...state, type};
      } else if (state.length > 1) {
        state = {...state, ReplaceType.match, type};
      }
    }
    unawaited(StorageService.setEnumSet(AppKeys.matchType, state));
  }
}

@riverpod
class SelectedKeepType extends _$SelectedKeepType {
  @override
  Set<KeepType> build() =>
      StorageService.getEnumSet(AppKeys.reverseType, KeepType.values);
  void update(KeepType type) {
    state.contains(type)
        ? state = state.where((e) => e != type).toSet()
        : state = {...state, type};
    unawaited(StorageService.setEnumSet(AppKeys.reverseType, state));
  }
}

/// 分隔条比例是会话级偏好：没有监听者时也要留着，否则切走再回来就回到 1:1。
///
/// 落盘的时机是「一次调整结束」而不是拖动中（[SplitPane.onRatiosCommitted]
/// 那条链路），所以不会每帧写一次 prefs。底部的「保存」关着时，这个键会在下次
/// 启动被 `removeAllExcept(settingKeys)` 清掉 —— 所以这里不用判断开关，照常写
/// 即可，存档里留着的旧值也永远不会顶替掉默认的 1:1。
@Riverpod(keepAlive: true)
class SplitValues extends _$SplitValues {
  @override
  (int, int) build() {
    final int? left = StorageService.getInt(AppKeys.splitValues);
    if (left == null) return (1, 1);
    final int clamped = left.clamp(0, 10000);
    return (clamped, 10000 - clamped);
  }

  void update(List<double> ratios) {
    if (ratios.length < 2) return;
    final int left = (ratios[0] * 10000).round().clamp(0, 10000);
    final (int, int) next = (left, 10000 - left);
    if (state == next) return;
    state = next;
    unawaited(StorageService.setInt(AppKeys.splitValues, left));
  }
}

/* ---------- Appearance ---------- */
@riverpod
AppearanceSettings appearance(Ref ref) => AppearanceSettings(
  theme: ref.watch(currentThemeProvider),
  lightSeed: ref.watch(lightThemeColorProvider),
  darkSeed: ref.watch(darkThemeColorProvider),
  lightBackground: ref.watch(lightBackgroundColorProvider),
  darkBackground: ref.watch(darkBackgroundColorProvider),
  lightComponentSurface: ref.watch(lightComponentSurfaceColorProvider),
  darkComponentSurface: ref.watch(darkComponentSurfaceColorProvider),
  lightContainerSurface: ref.watch(lightContainerSurfaceColorProvider),
  darkContainerSurface: ref.watch(darkContainerSurfaceColorProvider),
  lightIcon: ref.watch(lightIconColorProvider),
  darkIcon: ref.watch(darkIconColorProvider),
  lightOutline: ref.watch(lightOutlineColorProvider),
  darkOutline: ref.watch(darkOutlineColorProvider),
  lightSync: ref.watch(isLightSyncProvider),
  darkSync: ref.watch(isDarkSyncProvider),
  lightTransparent: ref.watch(isLightTransparentProvider),
  darkTransparent: ref.watch(isDarkTransparentProvider),
);

@riverpod
class LightThemeColor extends _$LightThemeColor {
  @override
  int build() =>
      StorageService.getInt(AppKeys.lightColor) ?? AppColors.themeSeeds.first;

  void update(int value) {
    state = value;
    unawaited(StorageService.setInt(AppKeys.lightColor, value));
  }
}

@riverpod
class LightBackgroundColor extends _$LightBackgroundColor {
  @override
  int build() =>
      StorageService.getInt(AppKeys.lightBackgroundColor) ??
      AppColors.backgroundSeeds.first;

  void update(int value) {
    state = value;
    unawaited(StorageService.setInt(AppKeys.lightBackgroundColor, value));
  }
}

/// 控件底色：输入框 / 下拉面板 / 右键菜单 / tooltip 共用的表面色。
/// 同步背景打开时这些组件改成跟随页面背景，该值仅在不同步时生效。
@riverpod
class LightComponentSurfaceColor extends _$LightComponentSurfaceColor {
  @override
  int build() =>
      StorageService.getInt(AppKeys.lightComponentSurfaceColor) ??
      AppColors.controlSurface.toARGB32();

  void update(int value) {
    state = value;
    unawaited(StorageService.setInt(AppKeys.lightComponentSurfaceColor, value));
  }
}

@riverpod
class DarkComponentSurfaceColor extends _$DarkComponentSurfaceColor {
  @override
  int build() =>
      StorageService.getInt(AppKeys.darkComponentSurfaceColor) ??
      AppColors.darkControlSurface.toARGB32();

  void update(int value) {
    state = value;
    unawaited(StorageService.setInt(AppKeys.darkComponentSurfaceColor, value));
  }
}

/// 容器底色：NumberInput / EasyChip / IconBox 共用的表面色。
@riverpod
class LightContainerSurfaceColor extends _$LightContainerSurfaceColor {
  @override
  int build() =>
      StorageService.getInt(AppKeys.lightContainerSurfaceColor) ??
      AppColors.containerSurface.toARGB32();

  void update(int value) {
    state = value;
    unawaited(StorageService.setInt(AppKeys.lightContainerSurfaceColor, value));
  }
}

@riverpod
class DarkContainerSurfaceColor extends _$DarkContainerSurfaceColor {
  @override
  int build() =>
      StorageService.getInt(AppKeys.darkContainerSurfaceColor) ??
      AppColors.darkContainerSurface.toARGB32();

  void update(int value) {
    state = value;
    unawaited(StorageService.setInt(AppKeys.darkContainerSurfaceColor, value));
  }
}

@riverpod
class LightIconColor extends _$LightIconColor {
  @override
  int build() =>
      StorageService.getInt(AppKeys.lightIconColor) ??
      AppColors.icon.toARGB32();

  void update(int value) {
    state = value;
    unawaited(StorageService.setInt(AppKeys.lightIconColor, value));
  }
}

@riverpod
class LightOutlineColor extends _$LightOutlineColor {
  @override
  int build() =>
      StorageService.getInt(AppKeys.lightOutlineColor) ??
      AppColors.outline.toARGB32();

  void update(int value) {
    state = value;
    unawaited(StorageService.setInt(AppKeys.lightOutlineColor, value));
  }
}

@riverpod
class DarkThemeColor extends _$DarkThemeColor {
  @override
  int build() =>
      StorageService.getInt(AppKeys.darkColor) ?? AppColors.themeSeeds.first;

  void update(int value) {
    state = value;
    unawaited(StorageService.setInt(AppKeys.darkColor, value));
  }
}

@riverpod
class DarkBackgroundColor extends _$DarkBackgroundColor {
  @override
  int build() =>
      StorageService.getInt(AppKeys.darkBackgroundColor) ??
      AppColors.darkBackgroundSeeds.first;

  void update(int value) {
    state = value;
    unawaited(StorageService.setInt(AppKeys.darkBackgroundColor, value));
  }
}

@riverpod
class DarkIconColor extends _$DarkIconColor {
  @override
  int build() =>
      StorageService.getInt(AppKeys.darkIconColor) ??
      AppColors.darkIcon.toARGB32();

  void update(int value) {
    state = value;
    unawaited(StorageService.setInt(AppKeys.darkIconColor, value));
  }
}

@riverpod
class DarkOutlineColor extends _$DarkOutlineColor {
  @override
  int build() =>
      StorageService.getInt(AppKeys.darkOutlineColor) ??
      AppColors.darkOutline.toARGB32();

  void update(int value) {
    state = value;
    unawaited(StorageService.setInt(AppKeys.darkOutlineColor, value));
  }
}

/// 网格条目的显示宽度。放在 provider 里让顶部「自定义图片大小」弹窗改一次，
/// 网格排布、图片解码缓存、影视网格三处一起跟着变，不用各存一份。
@Riverpod(keepAlive: true)
class ViewImageWidth extends _$ViewImageWidth {
  @override
  int build() {
    final int value =
        StorageService.getInt(AppKeys.imageWidth) ?? AppNumber.imageSizes.first;
    return value.clamp(60, 600);
  }

  void update(int value) {
    if (value == state) return;
    state = value.clamp(60, 600);
    unawaited(StorageService.setInt(AppKeys.imageWidth, state));
  }

  /// 按预设档位切换：左键往下找更小的一档，右键往上找更大的一档。
  /// 当前是手输的自定义值时，从它两边的相邻档位起跳；到头就保持不变。
  void step(bool toLarger) {
    final List<int> sizes = AppNumber.imageSizes;
    final Iterable<int> candidates = toLarger ? sizes : sizes.reversed;
    for (final int size in candidates) {
      if (toLarger ? size > state : size < state) {
        update(size);
        return;
      }
    }
  }
}

/// 侧边菜单（左侧 action 面板）的宽度，用户在「设置 → 常规」里填。
///
/// 只存用户想要的值，「什么时候用」交给 [actionPanelWidthModeProvider]：
/// 选了「窗口 > N」而窗口不够宽时，ActionView 仍旧用默认宽度。
@Riverpod(keepAlive: true)
class ActionPanelWidth extends _$ActionPanelWidth {
  @override
  int build() {
    final int value =
        StorageService.getInt(AppKeys.actionWidth) ??
        AppNumber.actionWidth.toInt();
    return value.clamp(AppNumber.actionWidthMin, AppNumber.actionWidthMax);
  }

  void update(int value) {
    final int next = value.clamp(
      AppNumber.actionWidthMin,
      AppNumber.actionWidthMax,
    );
    if (next == state) return;
    state = next;
    unawaited(StorageService.setInt(AppKeys.actionWidth, next));
  }
}

/// 自定义宽度什么时候生效：一直用 / 窗口宽于 N 时才用。
@Riverpod(keepAlive: true)
class ActionPanelWidthMode extends _$ActionPanelWidthMode {
  @override
  ActionWidthMode build() =>
      StorageService.getEnum(AppKeys.actionWidthMode, ActionWidthMode.values);

  void update(ActionWidthMode value) {
    if (value == state) return;
    state = value;
    unawaited(
      StorageService.setEnum(
        AppKeys.actionWidthMode,
        ActionWidthMode.values,
        value,
      ),
    );
  }
}
