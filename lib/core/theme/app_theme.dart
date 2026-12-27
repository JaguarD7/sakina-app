import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';

/// Sakina Material 3 theme with Tajawal (Arabic UI), Inter (English/numbers),
/// and Amiri (Quranic text & ornamental calligraphy).
class AppTheme {
  AppTheme._();

  static TextStyle quranTextStyle({
    double fontSize = 26,
    Color color = AppColors.darkCharcoal,
    double height = 2.05,
    FontWeight fontWeight = FontWeight.w400,
  }) {
    return TextStyle(
      fontFamily: 'Amiri',
      fontSize: fontSize,
      color: color,
      height: height,
      fontWeight: fontWeight,
    );
  }

  static TextStyle numericStyle({
    double fontSize = 14,
    Color color = AppColors.darkCharcoal,
    FontWeight fontWeight = FontWeight.w600,
  }) {
    return TextStyle(
      fontFamily: 'Inter',
      fontSize: fontSize,
      color: color,
      fontWeight: fontWeight,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static ThemeData buildLightTheme({required bool isArabic}) {
    final fontFamily = isArabic ? 'Tajawal' : 'Inter';
    final baseTextTheme = ThemeData.light().textTheme.apply(
          fontFamily: fontFamily,
          bodyColor: AppColors.darkCharcoal,
          displayColor: AppColors.darkCharcoal,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: AppColors.warmOffWhite,
      colorScheme: const ColorScheme.light(
        primary: AppColors.deepForestOlive,
        onPrimary: AppColors.pureWhite,
        secondary: AppColors.mutedChampagneGold,
        onSecondary: AppColors.darkCharcoal,
        tertiary: AppColors.calmSageGreen,
        surface: AppColors.warmOffWhite,
        onSurface: AppColors.darkCharcoal,
        surfaceContainerHighest: AppColors.softCardTint,
        outline: AppColors.goldHairline,
      ),
      textTheme: baseTextTheme.copyWith(
        headlineLarge: baseTextTheme.headlineLarge?.copyWith(
          fontWeight: FontWeight.w800,
          color: AppColors.deepForestOlive,
        ),
        headlineMedium: baseTextTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: AppColors.deepForestOlive,
        ),
        titleLarge: baseTextTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: AppColors.darkCharcoal,
        ),
        titleMedium: baseTextTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: AppColors.darkCharcoal,
        ),
        bodyMedium: baseTextTheme.bodyMedium?.copyWith(
          color: AppColors.darkCharcoal,
          height: 1.5,
        ),
        bodySmall: baseTextTheme.bodySmall?.copyWith(
          color: AppColors.mutedOlive,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.warmOffWhite,
        foregroundColor: AppColors.deepForestOlive,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.softCardTint,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.goldHairline, width: 0.8),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.goldHairline,
        thickness: 0.8,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.deepForestOlive,
        contentTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: AppColors.pureWhite,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        behavior: SnackBarBehavior.floating,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.warmOffWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
    );
  }

  static ThemeData buildDarkTheme({required bool isArabic}) {
    final fontFamily = isArabic ? 'Tajawal' : 'Inter';
    final baseTextTheme = ThemeData.dark().textTheme.apply(
          fontFamily: fontFamily,
          bodyColor: AppColors.nightText,
          displayColor: AppColors.nightText,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: AppColors.nightBg,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.goldLight,
        onPrimary: AppColors.deepForestOliveDark,
        secondary: AppColors.mutedChampagneGold,
        onSecondary: AppColors.deepForestOliveDark,
        tertiary: AppColors.sageLight,
        surface: AppColors.nightCard,
        onSurface: AppColors.nightText,
        surfaceContainerHighest: AppColors.nightCardElevated,
        outline: AppColors.goldHairline,
      ),
      textTheme: baseTextTheme.copyWith(
        headlineLarge: baseTextTheme.headlineLarge?.copyWith(
          fontWeight: FontWeight.w800,
          color: AppColors.goldLight,
        ),
        headlineMedium: baseTextTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: AppColors.goldLight,
        ),
        titleLarge: baseTextTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: AppColors.nightText,
        ),
        titleMedium: baseTextTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: AppColors.nightText,
        ),
        bodyMedium: baseTextTheme.bodyMedium?.copyWith(
          color: AppColors.nightText,
          height: 1.5,
        ),
        bodySmall: baseTextTheme.bodySmall?.copyWith(
          color: AppColors.nightMuted,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.nightBg,
        foregroundColor: AppColors.goldLight,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.nightCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.goldHairline, width: 0.8),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.goldHairline,
        thickness: 0.8,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.nightCardElevated,
        contentTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: AppColors.nightText,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        behavior: SnackBarBehavior.floating,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.nightCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
    );
  }
}
