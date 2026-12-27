import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// Palet warna dan tipografi resmi ShiftMart sesuai `shiftmart_design_system.md`.
class ShiftMartColors {
  ShiftMartColors._();

  // Brand / Light Scheme
  static const Color primary = Color(0xFF3525CD);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryContainer = Color(0xFF4F46E5);
  static const Color onPrimaryContainer = Color(0xFFFFFFFF);

  static const Color secondary = Color(0xFF58579B);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color secondaryContainer = Color(0xFFE2DFFF);
  static const Color onSecondaryContainer = Color(0xFF2A276A);

  static const Color tertiary = Color(0xFF7E3000);
  static const Color tertiaryContainer = Color(0xFFFFDBCC);
  static const Color onTertiaryContainer = Color(0xFF571F00);

  static const Color error = Color(0xFFBA1A1A);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onErrorContainer = Color(0xFF93000A);

  static const Color background = Color(0xFFF7F8FC);
  static const Color surface = Color(0xFFF7F8FC);
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow = Color(0xFFF5F2FF);
  static const Color surfaceContainer = Color(0xFFF0ECF9);
  static const Color surfaceContainerHigh = Color(0xFFEAE6F4);
  static const Color surfaceContainerHighest = Color(0xFFE4E1EE);

  static const Color onSurface = Color(0xFF1B1B24);
  static const Color onSurfaceVariant = Color(0xFF464555);
  static const Color outline = Color(0xFF777587);
  static const Color outlineVariant = Color(0xFFE4E1EE);

  // Semantic Status Colors
  static const Color success = Color(0xFF0D7A52);
  static const Color onSuccess = Color(0xFFFFFFFF);
  static const Color successContainer = Color(0xFFDCFCE7);
  static const Color onSuccessContainer = Color(0xFF065F46);

  static const Color warning = Color(0xFF9A5B00);
  static const Color onWarning = Color(0xFFFFFFFF);
  static const Color warningContainer = Color(0xFFFEF3C7);
  static const Color onWarningContainer = Color(0xFF78350F);

  static const Color info = Color(0xFF1D4ED8);
  static const Color onInfo = Color(0xFFFFFFFF);
  static const Color infoContainer = Color(0xFFDBEAFE);
  static const Color onInfoContainer = Color(0xFF1E40AF);
}

class ShiftMartTheme {
  ShiftMartTheme._();

  /// Dapat dimatikan saat widget test offline agar `google_fonts` tidak gagal
  /// memuat berkas font tanpa akses jaringan.
  static bool useGoogleFonts = true;

  static TextStyle _displayFont({
    required double fontSize,
    required double height,
    double? letterSpacing,
    Color? color,
  }) {
    final base = TextStyle(
      fontSize: fontSize,
      fontWeight: FontWeight.w400,
      height: height,
      letterSpacing: letterSpacing,
      color: color ?? ShiftMartColors.onSurface,
    );
    return useGoogleFonts ? GoogleFonts.alata(textStyle: base) : base;
  }

  static TextStyle _sansFont({
    required double fontSize,
    required FontWeight fontWeight,
    required double height,
    double? letterSpacing,
    Color? color,
  }) {
    final base = TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
      color: color ?? ShiftMartColors.onSurface,
    );
    return useGoogleFonts ? GoogleFonts.instrumentSans(textStyle: base) : base;
  }

  static TextStyle displayLgMobile({Color? color}) => _displayFont(
        fontSize: 28,
        height: 34 / 28,
        letterSpacing: -0.25,
        color: color,
      );

  static TextStyle headlineLg({Color? color}) => _displayFont(
        fontSize: 24,
        height: 30 / 24,
        letterSpacing: -0.25,
        color: color,
      );

  static TextStyle headlineMd({Color? color}) => _displayFont(
        fontSize: 20,
        height: 26 / 20,
        color: color,
      );

  static TextStyle titleLg({Color? color}) => _sansFont(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 24 / 18,
        color: color,
      );

  static TextStyle titleMd({Color? color}) => _sansFont(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 20 / 15,
        color: color,
      );

  static TextStyle bodyLg({Color? color}) => _sansFont(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 22 / 15,
        color: color,
      );

  static TextStyle bodyMd({Color? color}) => _sansFont(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 20 / 14,
        color: color,
      );

  static TextStyle bodySm({Color? color}) => _sansFont(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 16 / 12,
        letterSpacing: 0.1,
        color: color ?? ShiftMartColors.onSurfaceVariant,
      );

  static TextStyle labelLg({Color? color}) => _sansFont(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 20 / 14,
        letterSpacing: 0.1,
        color: color,
      );

  static TextStyle labelMd({Color? color}) => _sansFont(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 16 / 12,
        letterSpacing: 0.2,
        color: color,
      );

  static TextStyle labelSm({Color? color}) => _sansFont(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 14 / 12,
        letterSpacing: 0.2,
        color: color ?? ShiftMartColors.onSurfaceVariant,
      );

  static TextStyle monoMd({Color? color, FontWeight? fontWeight}) {
    final base = TextStyle(
      fontSize: 13,
      fontWeight: fontWeight ?? FontWeight.w500,
      height: 18 / 13,
      color: color ?? ShiftMartColors.onSurface,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return useGoogleFonts ? GoogleFonts.redHatMono(textStyle: base) : base;
  }

  static ThemeData lightTheme() {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: ShiftMartColors.surface,
      colorScheme: const ColorScheme.light(
        primary: ShiftMartColors.primary,
        onPrimary: ShiftMartColors.onPrimary,
        primaryContainer: ShiftMartColors.primaryContainer,
        onPrimaryContainer: ShiftMartColors.onPrimaryContainer,
        secondary: ShiftMartColors.secondary,
        onSecondary: ShiftMartColors.onSecondary,
        secondaryContainer: ShiftMartColors.secondaryContainer,
        onSecondaryContainer: ShiftMartColors.onSecondaryContainer,
        tertiary: ShiftMartColors.tertiary,
        tertiaryContainer: ShiftMartColors.tertiaryContainer,
        onTertiaryContainer: ShiftMartColors.onTertiaryContainer,
        error: ShiftMartColors.error,
        onError: ShiftMartColors.onError,
        errorContainer: ShiftMartColors.errorContainer,
        onErrorContainer: ShiftMartColors.onErrorContainer,
        surface: ShiftMartColors.surface,
        onSurface: ShiftMartColors.onSurface,
        onSurfaceVariant: ShiftMartColors.onSurfaceVariant,
        outline: ShiftMartColors.outline,
        outlineVariant: ShiftMartColors.outlineVariant,
      ),
      textTheme: TextTheme(
        displaySmall: displayLgMobile(),
        headlineMedium: headlineLg(),
        headlineSmall: headlineMd(),
        titleLarge: titleLg(),
        titleMedium: titleMd(),
        bodyLarge: bodyLg(),
        bodyMedium: bodyMd(),
        bodySmall: bodySm(),
        labelLarge: labelLg(),
        labelMedium: labelMd(),
        labelSmall: labelSm(),
      ),
      cardTheme: CardThemeData(
        color: ShiftMartColors.surfaceContainerLowest,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: ShiftMartColors.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ShiftMartColors.surfaceContainerLowest,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: ShiftMartColors.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: ShiftMartColors.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: ShiftMartColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: ShiftMartColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: ShiftMartColors.error, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: ShiftMartColors.primary,
          foregroundColor: ShiftMartColors.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: labelLg(),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
