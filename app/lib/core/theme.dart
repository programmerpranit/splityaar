import 'package:material_ui/material_ui.dart';

/// The "rupee note print" look from the SplitYaar design: paper and ink,
/// ₹200-note yellow for the main action, and a rupee-note tint per group.
/// Bundled font families (see pubspec.yaml). Nothing is fetched at runtime.
class Fonts {
  static const sans = 'SchibstedGrotesk';
  static const devanagari = 'Mukta';
  static const mono = 'IBMPlexMono';

  /// Mukta fills in Devanagari (language names, member names) on English
  /// screens, since Schibsted Grotesk has Latin only.
  static const fallback = [devanagari];
}

class Brand {
  static const paper = Color(0xFFF4F3EE);
  static const ink = Color(0xFF10231A);
  static const muted = Color(0xFF5A6660);
  static const card = Color(0xFFFFFFFF);
  static const yellow = Color(0xFFFFCB2F);
  static const green = Color(0xFF0A7A4A);
  static const red = Color(0xFFC2381F);
  static const dash = Color(0xFFDEDCD3);
}

/// Group colours, each taken from a rupee note: a light tint for the card
/// and a stronger accent for avatars and guilloche lines.
class NoteColor {
  const NoteColor(this.key, this.label, this.tint, this.accent);
  final String key;
  final String label;
  final Color tint;
  final Color accent;

  static const all = [
    NoteColor('teal', '₹10 teal', Color(0xFFDCF2F7), Color(0xFF7ED3E6)),
    NoteColor('magenta', '₹2000 magenta', Color(0xFFFBE1ED), Color(0xFFE0428F)),
    NoteColor('olive', '₹20 green', Color(0xFFEEF3D2), Color(0xFFC9D86B)),
    NoteColor('peach', '₹50 peach', Color(0xFFFCE6DD), Color(0xFFF6B39C)),
    NoteColor('stone', '₹500 stone', Color(0xFFF1E5DB), Color(0xFFC9B39E)),
    NoteColor('yellow', '₹200 yellow', Color(0xFFFFF1C4), Color(0xFFFFCB2F)),
  ];

  static NoteColor of(String key) =>
      all.firstWhere((c) => c.key == key, orElse: () => all.first);
}

/// Avatar colours for members, cycled by position.
const memberColors = [
  Color(0xFF7ED3E6),
  Color(0xFFC9D86B),
  Color(0xFFF6B39C),
  Color(0xFFE0428F),
  Color(0xFFFFCB2F),
  Color(0xFFC9B39E),
];

TextStyle monoLabel({double size = 10, Color color = Brand.muted}) =>
    TextStyle(
      fontFamily: Fonts.mono,
      fontFamilyFallback: Fonts.fallback,
      fontSize: size,
      fontWeight: FontWeight.w600,
      letterSpacing: size * 0.08,
      color: color,
    );

TextStyle bigNumber({double size = 50, Color color = Brand.ink}) =>
    TextStyle(
      fontFamily: Fonts.sans,
      fontFamilyFallback: Fonts.fallback,
      fontSize: size,
      fontWeight: FontWeight.w900,
      letterSpacing: -size * 0.035,
      height: 1,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

ThemeData buildTheme(Locale locale) {
  // Mukta covers Devanagari for Hindi and Marathi.
  final devanagari = locale.languageCode == 'hi' || locale.languageCode == 'mr';
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: devanagari ? Fonts.devanagari : Fonts.sans,
    fontFamilyFallback: devanagari ? const [Fonts.sans] : Fonts.fallback,
  ).textTheme;
  final text = base.apply(bodyColor: Brand.ink, displayColor: Brand.ink);
  const border = BorderSide(color: Brand.ink, width: 2);
  return ThemeData(
    useMaterial3: true,
    fontFamily: devanagari ? Fonts.devanagari : Fonts.sans,
    fontFamilyFallback: devanagari ? const [Fonts.sans] : Fonts.fallback,
    scaffoldBackgroundColor: Brand.paper,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Brand.yellow,
      surface: Brand.paper,
      primary: Brand.ink,
      onPrimary: Brand.yellow,
      secondary: Brand.yellow,
      error: Brand.red,
    ),
    textTheme: text.copyWith(
      headlineSmall: text.headlineSmall
          ?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.8),
      titleLarge: text.titleLarge
          ?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.6),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Brand.paper,
      foregroundColor: Brand.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: text.titleLarge
          ?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.6),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Brand.card,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14), borderSide: border),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14), borderSide: border),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Brand.ink, width: 2.5)),
      labelStyle: const TextStyle(color: Brand.muted),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Brand.ink,
        backgroundColor: Brand.card,
        side: border,
        minimumSize: const Size(44, 44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Brand.ink,
        minimumSize: const Size(44, 44),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Brand.card,
      selectedColor: Brand.yellow,
      side: border,
      labelStyle: const TextStyle(color: Brand.ink, fontWeight: FontWeight.w700),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    ),
    dividerColor: Brand.dash,
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: Brand.ink,
      contentTextStyle: TextStyle(color: Brand.paper),
      actionTextColor: Brand.yellow,
    ),
  );
}
