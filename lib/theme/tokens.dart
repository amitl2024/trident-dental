import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Trident design tokens.
/// Direction: calm, exact, reassuring — a clinical treatment room.
/// Neutral graphite surfaces, one teal accent, rust only for "needs attention".
class T {
  // Direction A "Clinical Calm" (Stitch design system)
  static const bg = Color(0xFFF6FAFA); // surface
  static const surface = Color(0xFFFFFFFF); // surface-container-lowest
  static const sunk = Color(0xFFECF5F4); // surface-container-low
  static const sunk2 = Color(0xFFE2F0EE); // surface-container
  static const line = Color(0xFFD5E4E2); // outline-variant

  // Text roles (deep navy ink)
  static const ink = Color(0xFF12324D);
  static const inkSoft = Color(0xFF3F5A70);
  static const inkFaint = Color(0xFF6E8295);

  // Primary: mint-teal
  static const teal = Color(0xFF005F59);
  static const tealDeep = Color(0xFF12324D);
  static const tealSoft = Color(0xFFD5F0EC);

  // Money to collect / waiting
  static const coral = Color(0xFF8C5300);
  static const coralSoft = Color(0xFFFFF4E0);

  // Semantic
  static const good = Color(0xFF0D5E3A);
  static const goodSoft = Color(0xFFE3F5EC);
  static const warn = Color(0xFF8C5300);
  static const warnSoft = Color(0xFFFFF4E0);
  static const danger = Color(0xFFA62628);
  static const dangerSoft = Color(0xFFFDECEC);

  // Breakpoints
  static const phone = 640.0;
  static const wide = 1060.0;

  /// Headings: Red Hat Display.
  static TextStyle display(double size, {Color color = ink, FontWeight w = FontWeight.w700}) {
    final s = size >= 56
        ? 40.0
        : size >= 40
            ? 32.0
            : size >= 34
                ? 30.0
                : size >= 28
                    ? 26.0
                    : size >= 24
                        ? 21.0
                        : size >= 20
                            ? 18.0
                            : size;
    return GoogleFonts.getFont(
      'Red Hat Display',
      fontSize: s,
      color: color,
      fontWeight: w.value < 600 ? FontWeight.w600 : FontWeight.w700,
      height: 1.2,
      letterSpacing: s >= 26 ? -0.015 * s : 0,
    );
  }

  /// Body: Commissioner.
  static TextStyle body(double size, {Color color = ink, FontWeight w = FontWeight.w400, double height = 1.4}) =>
      GoogleFonts.getFont(
        'Commissioner',
        fontSize: size,
        color: color,
        fontWeight: w.value > 700 ? FontWeight.w700 : w,
        height: height,
      );

  /// Figures: tokens, times, amounts.
  static TextStyle num(double size, {Color color = ink, FontWeight w = FontWeight.w600}) => GoogleFonts.getFont(
        'Red Hat Mono',
        fontSize: size * 0.96,
        color: color,
        fontWeight: w.value > 700 ? FontWeight.w700 : w,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static List<BoxShadow> lift = const [
    BoxShadow(color: Color(0x0D12324D), blurRadius: 12, offset: Offset(0, 4)),
  ];
  static List<BoxShadow> float = const [
    BoxShadow(color: Color(0x1A12324D), blurRadius: 32, offset: Offset(0, 12)),
  ];

  static const ease = Cubic(0.22, 1, 0.36, 1);
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: T.bg,
    colorScheme: ColorScheme.fromSeed(seedColor: T.teal, surface: T.surface, primary: T.teal, secondary: T.teal),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
  );
  OutlineInputBorder b(Color c, double w) => OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c, width: w));
  return base.copyWith(
    textTheme: GoogleFonts.getTextTheme('Commissioner', base.textTheme).apply(bodyColor: T.ink, displayColor: T.ink),
    dividerColor: T.line,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: T.sunk,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      hintStyle: T.body(15, color: T.inkFaint),
      labelStyle: T.body(14, color: T.inkSoft),
      border: b(T.sunk, 1),
      enabledBorder: b(T.sunk, 1),
      focusedBorder: b(T.teal, 1.5),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: T.ink,
      contentTextStyle: T.body(14, color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: T.ink, borderRadius: BorderRadius.circular(6)),
      textStyle: T.body(12.5, color: Colors.white),
    ),
    switchTheme: SwitchThemeData(
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    dialogTheme: DialogThemeData(backgroundColor: T.surface, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: T.surface,
      headerBackgroundColor: T.surface,
      headerForegroundColor: T.ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: T.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}
