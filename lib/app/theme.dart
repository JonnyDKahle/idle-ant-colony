import 'package:flutter/material.dart';

/// Dark, atmospheric, underground palette (spec §4). Mirrors the pixel-art
/// asset palette so UI and scene feel like one world.
class AppColors {
  static const Color background = Color(0xFF120E0B);
  static const Color panel = Color(0xFF201913);
  static const Color panelLight = Color(0xFF2C2219);
  static const Color soil = Color(0xFF3A2A1C);
  static const Color parchment = Color(0xFFD9CBB0);
  static const Color parchmentDim = Color(0xFF968C78);
  static const Color accent = Color(0xFFD6B45A);
  static const Color danger = Color(0xFFB04434);
  static const Color queen = Color(0xFF7A2F2F);
  static const Color mushroom = Color(0xFF7D6B9E);
}

class AppTheme {
  static ThemeData dark() {
    const base = ColorScheme.dark(
      surface: AppColors.background,
      primary: AppColors.accent,
      secondary: AppColors.mushroom,
      error: AppColors.danger,
      onSurface: AppColors.parchment,
      onPrimary: AppColors.background,
    );

    final textTheme = const TextTheme().apply(
      bodyColor: AppColors.parchment,
      displayColor: AppColors.parchment,
      fontFamily: 'monospace',
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: base,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      textTheme: textTheme,
      fontFamily: 'monospace',
      splashFactory: NoSplash.splashFactory,
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.panelLight,
          foregroundColor: AppColors.parchment,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4),
            side: const BorderSide(color: AppColors.soil, width: 1.5),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
          ),
        ),
      ),
    );
  }
}
