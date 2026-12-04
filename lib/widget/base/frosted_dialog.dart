import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// 磨砂背景的对话框路由：把下面的页面整体高斯模糊，再盖一层随主题变化的
/// 半透明蒙版（亮色盖白、暗色盖黑），弹窗本身保持清晰、不透明。
///
/// 网页里那套 `backdrop-filter: blur() + rgba(255,255,255,.4)` 就是这两步。
/// 和 `showDialog` 的差别只有背景和过渡，内容照旧传 `builder`。
///
/// 四个关键点（改之前先看）：
///
/// - `barrierColor` 必须是透明的。默认那层黑遮罩会先画在页面上面，再被一起
///   模糊，结果整屏发灰——这是「磨砂做出来像蒙了层脏玻璃」的最常见原因。
/// - `ClipRect` 包住 [BackdropFilter]，否则模糊采样会取到边界外的内容，四边
///   留一条暗边。
/// - `sigma` 跟着入场动画从 0 长到目标值：一是入场不突兀，二是背景静止时
///   模糊只在这段动画里反复重算。背景里有视频、进度条这类持续刷新的内容时，
///   把它们停掉或把 `sigma` 降到 4 左右，否则每帧都要重新模糊。
/// - 曲线**不能**用 `easeOutCubic`。它把 70% 的变化量挤在前 1/3 的时间里，
///   后 2/3 几乎不动，观感就是「闪一下就没动画了」——这正是之前 240ms +
///   0.94 缩放看起来像「直接蹦出来」的原因。[Curves.easeOutQuad] 把变化摊得
///   更匀，同样是 300ms，全程都看得出在动。
///
/// 弹窗本体的动画拆成两套：
///
/// - 透明度走线性（`animation` 原值），保证任何一类设备掉几帧也还是「渐显」；
/// - 缩放 / 上浮走 `easeOutQuad`，从 [scaleBegin] 起来、同时往上抬
///   [slideBegin]（相对弹窗高度的比例，高面板约 35px、小弹窗约 7px）。
///
/// 退出用独立的 [reverseDuration]（比入场短）：用户已经做完决定，不需要再
/// 看一遍完整的收起过程。`showGeneralDialog` 没有这个参数，所以这里用
/// [PageRouteBuilder] 自己推路由，行为与它一致（非 opaque + 透明 barrier）。
Future<T?> showFrostedDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  double sigma = 6.0,
  double veilOpacity = 0.25,
  Duration duration = const Duration(milliseconds: 300),
  Duration reverseDuration = const Duration(milliseconds: 160),
  double scaleBegin = 0.88,
  double slideBegin = 0.035,
}) {
  return Navigator.of(context, rootNavigator: true).push<T>(
    PageRouteBuilder<T>(
      // 非 opaque：下层页面要继续绘制，BackdropFilter 才采得到东西。
      opaque: false,
      barrierDismissible: barrierDismissible,
      barrierColor: Colors.transparent,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      transitionDuration: duration,
      reverseTransitionDuration: reverseDuration,
      pageBuilder: (BuildContext routeContext, _, _) => builder(routeContext),
      transitionsBuilder:
          (
            BuildContext context,
            Animation<double> animation,
            Animation<double> secondaryAnimation,
            Widget child,
          ) {
            final Animation<double> curve = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutQuad,
              reverseCurve: Curves.easeInQuad,
            );
            return Stack(
              children: <Widget>[
                Positioned.fill(
                  // ColoredBox 默认按 opaque 参与命中测试，不挡掉点击的话
                  // 「点遮罩关闭」会被这一层吃掉，只能靠关闭按钮。
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: curve,
                      builder: (BuildContext context, Widget? _) {
                        // 在 builder 里读主题，而不是打开弹窗时读一次存进闭包：
                        // 设置里切主题后 MyApp 重建，这里会跟着 rebuild；存进
                        // 闭包的话蒙版永远是打开那一刻的颜色，切到深色还是白蒙版。
                        // 按背景实际亮度判断（同 BaseDialog 的阴影）：项目允许
                        // 自定义「暗色主题 + 浅色底」，跟着 brightness 走会反。
                        final Color surface = Theme.of(context)
                            .scaffoldBackgroundColor;
                        final bool dark =
                            ThemeData.estimateBrightnessForColor(surface) ==
                            Brightness.dark;
                        final Color veil = dark ? Colors.black : Colors.white;
                        final double t = curve.value;
                        return ClipRect(
                          child: BackdropFilter(
                            filter: ImageFilter.blur(
                              sigmaX: sigma * t,
                              sigmaY: sigma * t,
                            ),
                            child: ColoredBox(
                              color: veil.withValues(alpha: veilOpacity * t),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                Center(
                  child: FadeTransition(
                    // 线性淡入，和下面的缩放分开控制。
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: Offset(0, slideBegin),
                        end: Offset.zero,
                      ).animate(curve),
                      child: ScaleTransition(
                        scale: Tween<double>(
                          begin: scaleBegin,
                          end: 1,
                        ).animate(curve),
                        child: child,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
    ),
  );
}

/// 小弹窗（确认提示、单行输入）用的版本：缩放和上浮都收紧。
///
/// 0.88 / 3.5% 是按设置面板那种大面积面板调的。同样的比例套到 420px 宽、
/// 两百来像素高的小卡片上，观感会「晃」——它相对自身尺寸的位移比例更夸张。
/// 这里收到 0.93 / 1.8%，时长也压到 220ms：小卡片本来就没有多少内容要跟着
/// 一起展开，拖长了反而显得拖沓。
Future<T?> showFrostedCompactDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  double sigma = 6.0,
  double veilOpacity = 0.25,
}) => showFrostedDialog<T>(
  context: context,
  builder: builder,
  barrierDismissible: barrierDismissible,
  sigma: sigma,
  veilOpacity: veilOpacity,
  duration: const Duration(milliseconds: 220),
  reverseDuration: const Duration(milliseconds: 140),
  scaleBegin: 0.93,
  slideBegin: 0.018,
);
