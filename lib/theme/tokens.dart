import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Design tokens: white enamel and steel greys, one surgical-drape blue, peach for the main action on it.
class T {
  static const bg = Color(0xFFF5F7F9);
  static const surface = Color(0xFFFFFFFF);
  static const sunk = Color(0xFFEDF0F3);
  static const sunk2 = Color(0xFFE5E9ED);
  static const line = Color(0xFFDEE3E8);

  // Text roles
  static const ink = Color(0xFF18222D);
  static const inkSoft = Color(0xFF4A5663);
  static const inkFaint = Color(0xFF5F6B78);

  // The one accent
  static const brand = Color(0xFF1A5BA6);
  static const brandSoft = Color(0xFFE5EEF8);
  static const peach = Color(0xFFFFCFA8);

  // Semantic
  static const good = Color(0xFF14694A);
  static const goodSoft = Color(0xFFE1F1EA);
  static const warn = Color(0xFF9A4A0F);
  static const warnSoft = Color(0xFFFCEBDD);
  static const wa = Color(0xFF0B6B3A); // WhatsApp buttons only
  static const waSoft = Color(0xFFDDF6E6);
  static const danger = Color(0xFFB3261E);
  static const dangerSoft = Color(0xFFFBE9E7);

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
    return GoogleFonts.ibmPlexSans(fontSize: s, color: color, fontWeight: s >= 24 ? FontWeight.w500 : FontWeight.w600, height: 1.2, letterSpacing: s >= 24 ? -0.01 * s : 0);
  }

  /// IBM Plex Sans everywhere: 12, 13, 14, 15, 16, 18. Weight 600 is for names and buttons.
  static TextStyle body(double size, {Color color = ink, FontWeight w = FontWeight.w400, double height = 1.4}) =>
      GoogleFonts.ibmPlexSans(fontSize: size, color: color, fontWeight: w, height: height, letterSpacing: 0);

  /// For text that may be Marathi or Hindi: the same family, drawn for Devanagari.
  static TextStyle multi(TextStyle s) => s.copyWith(fontFamilyFallback: [GoogleFonts.ibmPlexSansDevanagari(fontWeight: s.fontWeight).fontFamily!]);

  /// Fetched at start, so the first switch to Marathi or Hindi shows the right letters at once.
  static void loadDevanagari() {
    for (final w in const [FontWeight.w400, FontWeight.w500, FontWeight.w600]) {
      GoogleFonts.ibmPlexSansDevanagari(fontWeight: w);
    }
  }

  /// Figures: tokens, times, amounts. Digits line up in columns.
  static TextStyle num(double size, {Color color = ink, FontWeight w = FontWeight.w600}) =>
      body(size, color: color, w: w).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  static List<BoxShadow> lift = const [
    BoxShadow(color: Color(0x0D18222D), blurRadius: 2, offset: Offset(0, 1)),
  ];
  static List<BoxShadow> float = const [
    BoxShadow(color: Color(0x1A18222D), blurRadius: 24, offset: Offset(0, 8)),
  ];

  static const ease = Cubic(0.22, 1, 0.36, 1);
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: T.bg,
    colorScheme: ColorScheme.fromSeed(seedColor: T.brand, surface: T.surface, primary: T.brand, secondary: T.brand),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
  );
  OutlineInputBorder b(Color c, double w) => OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c, width: w));
  return base.copyWith(
    textTheme: GoogleFonts.ibmPlexSansTextTheme(base.textTheme).apply(bodyColor: T.ink, displayColor: T.ink),
    dividerColor: T.line,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: T.sunk,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      hintStyle: T.body(15, color: T.inkFaint),
      labelStyle: T.body(14, color: T.inkSoft),
      border: b(T.sunk, 1),
      enabledBorder: b(T.sunk, 1),
      focusedBorder: b(T.brand, 1.5),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: T.ink,
      contentTextStyle: T.body(14, color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: T.ink, borderRadius: BorderRadius.circular(6)),
      textStyle: T.body(13, color: Colors.white),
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
