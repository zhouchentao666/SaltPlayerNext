import 'package:flutter/material.dart';

/// Halite 设计令牌：对齐 Salt Player 的"轻、透、圆、留白"观感。
abstract final class HaliteTheme {
  static const double sidebarWidth = 226;
  static const double playerBarHeight = 76;
  static const double rowHeight = 66;
  static const double coverSize = 46;
  static const double radius = 14;

  static const Color accent = Color(0xFF2F7BF6);
  static const Color accentSoft = Color(0xFFE8F1FF);
  static const Color ambientBlue = Color(0xFF93C4FF);
  static const Color ambientOrange = Color(0xFFFFB98A);
  static const Color ink = Color(0xFF1B1D21);
  static const Color inkSub = Color(0xFF6E737C);
  static const Color inkFaint = Color(0xFF9AA0A8);
  static const Color hq = Color(0xFFE8862E);

  // 玻璃层：数值经 Windows Acrylic / macOS Vibrant 调校，避免文字对比度不足。
  static const int glassTint = 0xFFFDFDFE;
  static const double glassOpacity = 0.62;
  static const Color glassColor = Color(0x9CFFFFFF);
  static const Color glassBorder = Color(0x33FFFFFF);
  static const Color hairline = Color(0x14000000);

  static const TextStyle navItem = TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500);
  static const TextStyle groupLetter = TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: inkSub);
  static const TextStyle title = TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: ink);
  static const TextStyle subtitle = TextStyle(fontSize: 11.5, color: inkSub);
  static const TextStyle meta = TextStyle(fontSize: 12, color: inkFaint);

  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.light),
      scaffoldBackgroundColor: Colors.transparent,
      splashFactory: InkSparkle.splashFactory,
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(fontFamily: 'SystemFont', bodyColor: ink),
      dividerTheme: const DividerThemeData(color: hairline, thickness: 0.6, space: 0),
    );
  }
}
