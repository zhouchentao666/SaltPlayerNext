import 'package:flutter/material.dart';

/// 设计令牌。
///
/// 字体一致性：全局只用 w400（常规）与 w500（中等）两档字重，
/// 不再混用 w600/w700——中文字体普遍没有 600/700 字面，Flutter 会做"合成加粗"，
/// 与真实字重并排时出现粗细参差不齐。所有 TextStyle 都带同一条 fontFamilyFallback，
/// 保证中文回退字体在五平台一致，避免同一行里中英文用不同字体渲染。
abstract final class AppTheme {
  static const double sidebarWidth = 226;
  static const double titleBarHeight = 40;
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

  /// 纯白底 + 极淡描边，去掉半透明玻璃层带来的"灰一块白一块"。
  static const Color surface = Colors.white;
  static const Color sidebarSurface = Color(0xFFF7F8FA);
  static const Color cardBorder = Color(0xFFE6E8EC);
  static const Color hairline = Color(0xFFEDEFF2);
  static const Color hover = Color(0xFFF2F4F7);

  /// 中文回退链：Windows / macOS / Linux / 移动端的默认中文字体。
  static const List<String> fontFallback = <String>[
    'Microsoft YaHei UI',
    'Microsoft YaHei',
    'PingFang SC',
    'Noto Sans CJK SC',
    'WenQuanYi Micro Hei',
    'sans-serif',
  ];

  /// 唯一的文字样式入口。字重只允许 regular / medium。
  static TextStyle text(
    double size, {
    Color? color,
    FontWeight weight = FontWeight.w400,
    double? letterSpacing,
  }) =>
      TextStyle(
        fontSize: size,
        fontWeight: weight,
        color: color ?? ink,
        fontFamilyFallback: fontFallback,
        letterSpacing: letterSpacing,
        decoration: TextDecoration.none,
      );

  static TextStyle get navItem => text(13.5, color: inkSub);
  static TextStyle get groupLetter => text(14, color: inkSub, weight: FontWeight.w500);
  static TextStyle get title => text(13.5, weight: FontWeight.w500);
  static TextStyle get subtitle => text(11.5, color: inkSub);
  static TextStyle get meta => text(12, color: inkFaint);
  static TextStyle get pageTitle => text(24, weight: FontWeight.w500);
  static TextStyle get settingsRow => text(14);
  static TextStyle get buttonLabel => text(12, weight: FontWeight.w500);

  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.light),
      scaffoldBackgroundColor: surface,
      splashFactory: InkSparkle.splashFactory,
    );
    return base.copyWith(
      // 不指定 fontFamily：让平台默认拉丁字体生效，中文统一走 fontFallback。
      // apply(bodyColor) 只改颜色，不改字重，避免 Material 默认 textTheme 混入 w500/w600。
      textTheme: base.textTheme.apply(bodyColor: ink, fontFamilyFallback: fontFallback),
      dividerTheme: const DividerThemeData(color: hairline, thickness: 1, space: 0),
    );
  }
}
