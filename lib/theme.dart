import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Brand colours for the colourful look.
/// Burgundy (برغندي) look: deep wine gradients with a soft rose accent.
class AppColors {
  /// Main brand colour (burgundy). Kept under the old name used everywhere.
  static const violet = Color(0xFF800020);
  static const pink = Color(0xFFB8364F);
  static const orange = Color(0xFFD08C3E);
  static const background = Color(0xFFFBF5F6);
  static const ink = Color(0xFF2B1A1F);
  static const muted = Color(0xFF8A7479);
  static const openGreen = Color(0xFF12B76A);
  static const closedRed = Color(0xFFE5484D);
  static const star = Color(0xFFFFB400);

  static const brandGradient = LinearGradient(
    colors: [Color(0xFF4A0D1F), Color(0xFF800020), Color(0xFFA8324A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const actionGradient = LinearGradient(
    colors: [Color(0xFF6B0F27), Color(0xFFB8364F)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.violet,
    primary: AppColors.violet,
    secondary: AppColors.pink,
    surface: Colors.white,
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    // Cairo reads well in both Arabic and English.
    fontFamily: GoogleFonts.cairo().fontFamily,
    // Emoji and arrows come from the phone's own fonts.
    fontFamilyFallback: const ['Noto Color Emoji', 'Noto Sans Symbols'],
    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    // Smooth, modern screen changes (new screen fades and slides in).
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
    }),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      side: BorderSide.none,
    ),
  );
}

/// Soft coloured shadow used under cards.
List<BoxShadow> softShadow([Color color = AppColors.violet]) => [
      BoxShadow(
        color: color.withValues(alpha: 0.12),
        blurRadius: 18,
        offset: const Offset(0, 8),
      ),
    ];
