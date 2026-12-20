import 'dart:io' show Platform;

import 'package:flutter/widgets.dart';

import 'bridge.dart';
import 'theme.dart';

/// 跨平台窗口策略：
///  - 桌面：无边框窗口由原生侧创建（自定义标题栏在 Dart 侧绘制），
///    系统级亚克力能力保留但默认传纯白不透明参数，视觉上是干净的白底；
///  - 移动端：无"窗口背后"概念，直接用纯白实底。
///
/// 不使用 BackdropFilter 生成大位图，内存开销接近 0。
class Acrylic {
  Acrylic._();

  static bool get isDesktop =>
      Platform.isWindows || Platform.isMacOS || Platform.isLinux;

  static Future<bool> install() async {
    if (isDesktop) await SaltPlayerNextBridge.initWindow();
    return SaltPlayerNextBridge.applyAcrylic(
      tint: 0xFFFFFFFF,
      opacity: 1.0,
    );
  }
}

/// 实底容器：纯白背景 + 极淡描边。
/// 旧版这里是 BackdropFilter 玻璃层，与"背景纯白"冲突，故改为不透明面板。
class GlassPanel extends StatelessWidget {
  const GlassPanel({super.key, required this.child, this.radius = 18, this.blur = 24});

  final Widget child;
  final double radius;

  /// 保留参数以兼容调用点，实底下不产生模糊。
  final double blur;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: AppTheme.cardBorder, width: radius == 0 ? 0 : 0.8),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: child,
        ),
      );
}

/// 窗口底层：纯白，不再铺环境光渐变。
class AmbientLight extends StatelessWidget {
  const AmbientLight({super.key, this.active = false});

  final bool active;

  @override
  Widget build(BuildContext context) => const ColoredBox(color: AppTheme.surface);
}
