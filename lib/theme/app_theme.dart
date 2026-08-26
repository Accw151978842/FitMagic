import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// 設計 token，對應現有 web demo 嘅 styles.css `:root` / `[data-theme]` 變數。
/// 保持色系、圓角、字體一致，方便日後 Flutter <-> Web 對齊。
class AppColors extends ThemeExtension<AppColors> {
  final Color bg;
  final Color surface;
  final Color surfaceSolid;
  final Color surface2;
  final Color surface3;
  final Color border;
  final Color borderStrong;
  final Color text;
  final Color muted;
  final Color faint;
  final Color accent;
  final Color accent2;
  final Color accentInk;
  final Color accentSoft;
  final Color warm;
  final Color cTight;
  final Color cSnug;
  final Color cGood;
  final Color cLoose;
  final List<Color> bgGradient;

  const AppColors({
    required this.bg,
    required this.surface,
    required this.surfaceSolid,
    required this.surface2,
    required this.surface3,
    required this.border,
    required this.borderStrong,
    required this.text,
    required this.muted,
    required this.faint,
    required this.accent,
    required this.accent2,
    required this.accentInk,
    required this.accentSoft,
    required this.warm,
    required this.cTight,
    required this.cSnug,
    required this.cGood,
    required this.cLoose,
    required this.bgGradient,
  });

  static const light = AppColors(
    bg: Color(0xFFFDF7F0),
    surface: Color(0xD9FFFDFA),
    surfaceSolid: Color(0xFFFFFDFA),
    surface2: Color(0x0C784830),
    surface3: Color(0x14784830),
    border: Color(0x21785038),
    borderStrong: Color(0x3D785038),
    text: Color(0xFF33262A),
    muted: Color(0xFF7A6660),
    faint: Color(0xFF96827B),
    accent: Color(0xFFD9694A),
    accent2: Color(0xFFE88A68),
    accentInk: Color(0xFFFFFAF6),
    accentSoft: Color(0x1AD9694A),
    warm: Color(0xFFF6B394),
    cTight: Color(0xFFCF5140),
    cSnug: Color(0xFFBD7A1C),
    cGood: Color(0xFF1F8A68),
    cLoose: Color(0xFF3A6FC4),
    bgGradient: [Color(0xFFFFFDFA), Color(0xFFFAF1E7)],
  );

  static const dark = AppColors(
    bg: Color(0xFF151119),
    surface: Color(0xD6261E2A),
    surfaceSolid: Color(0xFF241D29),
    surface2: Color(0x0EFFF0E6),
    surface3: Color(0x17FFF0E6),
    border: Color(0x1AFFECE0),
    borderStrong: Color(0x30FFECE0),
    text: Color(0xFFF6ECE5),
    muted: Color(0xFFB8A7AD),
    faint: Color(0xFF9C8B94),
    accent: Color(0xFFF0906D),
    accent2: Color(0xFFFFB094),
    accentInk: Color(0xFF33150C),
    accentSoft: Color(0x26F0906D),
    warm: Color(0xFFFFD9C2),
    cTight: Color(0xFFF4837A),
    cSnug: Color(0xFFEEB063),
    cGood: Color(0xFF6ED0AC),
    cLoose: Color(0xFF86B0F0),
    bgGradient: [Color(0xFF1D1722), Color(0xFF151119)],
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) => this;
}

class AppRadius {
  static const xs = 10.0;
  static const sm = 14.0;
  static const md = 20.0;
  static const lg = 26.0;
  static const xl = 34.0;
}

class AppSpace {
  static const s1 = 4.0;
  static const s2 = 8.0;
  static const s3 = 12.0;
  static const s4 = 16.0;
  static const s5 = 20.0;
  static const s6 = 24.0;
  static const s8 = 32.0;
}

ThemeData buildAppTheme(Brightness brightness) {
  final c = brightness == Brightness.light ? AppColors.light : AppColors.dark;
  final base = brightness == Brightness.light ? ThemeData.light() : ThemeData.dark();
  final textTheme = GoogleFonts.nunitoTextTheme(base.textTheme).apply(
    bodyColor: c.text,
    displayColor: c.text,
  );

  return base.copyWith(
    scaffoldBackgroundColor: c.bg,
    extensions: [c],
    textTheme: textTheme,
    colorScheme: base.colorScheme.copyWith(
      primary: c.accent,
      secondary: c.accent2,
      surface: c.surfaceSolid,
      onSurface: c.text,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: c.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      foregroundColor: c.text,
    ),
    cardTheme: CardThemeData(
      color: c.surfaceSolid,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xl)),
    ),
    dividerColor: c.border,
    useMaterial3: true,
  );
}

extension AppColorsX on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>() ?? AppColors.light;
}
