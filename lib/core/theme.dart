import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  static const Color bg = Color(0xFF0A0A0B);
  static const Color surface = Color(0xFF141416);
  static const Color surfaceAlt = Color(0xFF1B1C1F);
  static const Color surfaceHigh = Color(0xFF232427);
  static const Color stroke = Color(0xFF2B2C31);
  static const Color strokeSoft = Color(0xFF1F2024);

  static const Color gold = Color(0xFFE9B44C);
  static const Color goldSoft = Color(0xFFF3D398);
  static const Color goldDeep = Color(0xFFBE8A2C);
  static const Color ink = Color(0xFF1A1206);

  static const Color text = Color(0xFFF7F3EA);
  static const Color textMuted = Color(0xFFA9A39A);
  static const Color textFaint = Color(0xFF726D66);

  static const Color success = Color(0xFF4FB286);
  static const Color warning = Color(0xFFE9B44C);
  static const Color danger = Color(0xFFE0604F);
  static const Color info = Color(0xFF5B9BD5);

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF3D398), Color(0xFFE9B44C), Color(0xFFC9962F)],
  );

  static const LinearGradient scrimBottom = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x00000000), Color(0xCC000000), Color(0xF20A0A0B)],
    stops: [0.35, 0.8, 1.0],
  );
}

/// Spacing scale — keeps every screen on the same rhythm.
class Space {
  const Space._();
  static const double x1 = 4;
  static const double x2 = 8;
  static const double x3 = 12;
  static const double x4 = 16;
  static const double x5 = 20;
  static const double x6 = 24;
  static const double x8 = 32;
  static const double x10 = 40;
  static const double x12 = 48;
}

class Radii {
  const Radii._();
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 28;
  static const double pill = 999;
}

class AppTheme {
  const AppTheme._();

  static ThemeData build({required bool arabic}) {
    final String family = arabic ? 'ElMessiri' : 'Inter';
    const ColorScheme scheme = ColorScheme.dark(
      primary: AppColors.gold,
      onPrimary: AppColors.ink,
      secondary: AppColors.goldSoft,
      onSecondary: AppColors.ink,
      surface: AppColors.surface,
      onSurface: AppColors.text,
      error: AppColors.danger,
      onError: Colors.white,
    );

    final TextTheme text = TextTheme(
      displayLarge: TextStyle(fontFamily: family, fontSize: 34, height: 1.15, fontWeight: FontWeight.w700, color: AppColors.text, letterSpacing: -0.4),
      displayMedium: TextStyle(fontFamily: family, fontSize: 28, height: 1.2, fontWeight: FontWeight.w700, color: AppColors.text, letterSpacing: -0.3),
      headlineMedium: TextStyle(fontFamily: family, fontSize: 22, height: 1.25, fontWeight: FontWeight.w700, color: AppColors.text),
      titleLarge: TextStyle(fontFamily: family, fontSize: 18, height: 1.3, fontWeight: FontWeight.w600, color: AppColors.text),
      titleMedium: TextStyle(fontFamily: family, fontSize: 16, height: 1.35, fontWeight: FontWeight.w600, color: AppColors.text),
      bodyLarge: TextStyle(fontFamily: family, fontSize: 15, height: 1.55, fontWeight: FontWeight.w400, color: AppColors.text),
      bodyMedium: TextStyle(fontFamily: family, fontSize: 14, height: 1.5, fontWeight: FontWeight.w400, color: AppColors.textMuted),
      bodySmall: TextStyle(fontFamily: family, fontSize: 12.5, height: 1.45, fontWeight: FontWeight.w400, color: AppColors.textMuted),
      labelLarge: TextStyle(fontFamily: family, fontSize: 14, height: 1.2, fontWeight: FontWeight.w600, color: AppColors.text, letterSpacing: 0.1),
      labelMedium: TextStyle(fontFamily: family, fontSize: 12, height: 1.2, fontWeight: FontWeight.w600, color: AppColors.textMuted, letterSpacing: 0.2),
      labelSmall: TextStyle(fontFamily: family, fontSize: 11, height: 1.2, fontWeight: FontWeight.w600, color: AppColors.textFaint, letterSpacing: 0.3),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: family,
      scaffoldBackgroundColor: AppColors.bg,
      canvasColor: AppColors.bg,
      colorScheme: scheme,
      textTheme: text,
      splashFactory: InkSparkle.splashFactory,
      dividerTheme: const DividerThemeData(color: AppColors.strokeSoft, thickness: 1, space: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: const IconThemeData(color: AppColors.text, size: 22),
        titleTextStyle: text.titleLarge,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceAlt,
        contentPadding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: Space.x4),
        hintStyle: text.bodyMedium?.copyWith(color: AppColors.textFaint),
        labelStyle: text.bodyMedium?.copyWith(color: AppColors.textMuted),
        errorStyle: text.bodySmall?.copyWith(color: AppColors.danger),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: const BorderSide(color: AppColors.stroke),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: const BorderSide(color: AppColors.stroke),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: const BorderSide(color: AppColors.gold, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.4),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceHigh,
        contentTextStyle: text.bodyLarge,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.md)),
        elevation: 0,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.lg)),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyLarge,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.gold),
    );
  }
}
