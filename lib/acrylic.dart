import 'dart:io' show Platform;
import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';

import 'bridge.dart';
import 'theme.dart';

/// 跨平台"亚克力"策略：
///  - Windows 11 : DWM Mica / Acrylic（系统合成器提供真实背景模糊，零额外内存）
///  - macOS      : NSVisualEffectView（同样由 WindowServer 合成）
///  - Linux      : KDE/Wayland blur-behind 属性；无合成器时退化到应用内渐变+噪点
///  - Android/iOS: 系统无"窗口背后"概念，用应用内 BackdropFilter 对封面光晕做毛玻璃
///
/// 共同点：都由系统合成器或 GPU 完成，Dart 侧不生成大位图，内存开销接近 0。
class Acrylic {
  Acrylic._();

  static bool get isDesktop =>
      Platform.isWindows || Platform.isMacOS || Platform.isLinux;

  static Future<bool> install() async {
    if (isDesktop) await HaliteBridge.initWindow();
    return HaliteBridge.applyAcrylic(
      tint: HaliteTheme.glassTint,
      opacity: HaliteTheme.glassOpacity,
    );
  }
}

/// 玻璃容器：桌面透明窗口下只保留极淡的染色层；
/// 移动端对背景光晕做真实高斯模糊（sigma 与 Salt Player 观感接近）。
class GlassPanel extends StatelessWidget {
  const GlassPanel({super.key, required this.child, this.radius = 18, this.blur = 24});

  final Widget child;
  final double radius;
  final double blur;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: HaliteTheme.glassColor,
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: HaliteTheme.glassBorder, width: 0.6),
            ),
            child: child,
          ),
        ),
      );
}

/// 窗口底层的环境光：两团柔和渐变（左上冷蓝、右下暖橙），
/// 系统亚克力会把它与桌面壁纸一起模糊，形成截图中的通透质感。
class AmbientLight extends StatelessWidget {
  const AmbientLight({super.key, this.active = false});

  /// 播放时蓝色光晕略微增强，跟随当前曲目。
  final bool active;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                HaliteTheme.ambientBlue.withOpacity(active ? 0.30 : 0.20),
                const Color(0xFFF7F8FA).withOpacity(0.72),
                HaliteTheme.ambientOrange.withOpacity(0.26),
              ],
              stops: const [0.0, 0.52, 1.0],
            ),
          ),
          child: Container(),
        ),
      );
}
