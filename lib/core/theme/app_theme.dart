import 'package:flutter/material.dart';
import 'app_text_styles.dart';

class AppColors {
  static const backgroundColor = Color(0xFF0D1117);
  static const surfaceColor = Color(0xFF161B22);
  static const elevatedSurfaceColor = Color(0xFF1E2530);
  static const accentAmber = Color(0xFFF0A500);
  static const textPrimary = Color(0xFFF0F6FC);
  static const textSecondary = Color(0xFF8B949E);
  static const textMuted = Color(0xFF484F58);
  static const borderColor = Color(0xFF30363D);
  static const successGreen = Color(0xFF3FB950);
  static const dangerRed = Color(0xFFFF6B6B);
}

class AppTheme {
  static const backgroundColor = Color(0xFF0D1117);
  static const surfaceColor = Color(0xFF161B22);
  static const elevatedSurfaceColor = Color(0xFF1E2530);
  static const accentAmber = Color(0xFFF0A500);
  static const textPrimary = Color(0xFFF0F6FC);
  static const textSecondary = Color(0xFF8B949E);
  static const textMuted = Color(0xFF484F58);
  static const borderColor = Color(0xFF30363D);
  static const successGreen = Color(0xFF3FB950);
  static const dangerRed = Color(0xFFFF6B6B);

  static const double cardRadius = 12.0;
  static const double chipRadius = 8.0;

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.backgroundColor,
      primaryColor: AppColors.accentAmber,
      colorScheme: const ColorScheme.dark(
        surface: AppColors.surfaceColor,
        primary: AppColors.accentAmber,
        secondary: AppColors.accentAmber,
        error: AppColors.dangerRed,
      ),
      dividerColor: AppColors.borderColor,
      textTheme: TextTheme(
        displayLarge: AppTextStyles.displayLarge,
        headlineLarge: AppTextStyles.headingLarge,
        headlineMedium: AppTextStyles.headingMedium,
        headlineSmall: AppTextStyles.headingSmall,
        bodyLarge: AppTextStyles.bodyLarge,
        bodyMedium: AppTextStyles.bodyMedium,
        bodySmall: AppTextStyles.bodySmall,
        labelMedium: AppTextStyles.labelMedium,
        labelSmall: AppTextStyles.labelSmall,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
        ),
      ),
    );
  }
}
