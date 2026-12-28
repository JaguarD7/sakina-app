import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';

/// Four curated luxury visual themes for Sakina (each with Light & Dark modes).
enum AppThemeStyle { emerald, rose, lavender, sapphire }

extension AppThemeStyleX on AppThemeStyle {
  String get id => name;

  static AppThemeStyle fromId(String? raw) {
    for (final s in AppThemeStyle.values) {
      if (s.name == raw) return s;
    }
    return AppThemeStyle.emerald;
  }

  String label({required bool isArabic}) {
    switch (this) {
      case AppThemeStyle.emerald:
        return isArabic ? 'زمردي أصيل' : 'Classic Emerald';
      case AppThemeStyle.rose:
        return isArabic ? 'وردي ناعم (ثيم البنات)' : 'Blossom Rose';
      case AppThemeStyle.lavender:
        return isArabic ? 'لافندر هادئ' : 'Soft Lavender';
      case AppThemeStyle.sapphire:
        return isArabic ? 'أزرق أندلسي' : 'Andalusian Sapphire';
    }
  }

  String shortLabel({required bool isArabic}) {
    switch (this) {
      case AppThemeStyle.emerald:
        return isArabic ? 'زمردي' : 'Emerald';
      case AppThemeStyle.rose:
        return isArabic ? 'وردي' : 'Rose';
      case AppThemeStyle.lavender:
        return isArabic ? 'لافندر' : 'Lavender';
      case AppThemeStyle.sapphire:
        return isArabic ? 'أندلسي' : 'Sapphire';
    }
  }

  String subtitle({required bool isArabic}) {
    switch (this) {
      case AppThemeStyle.emerald:
        return isArabic
            ? 'أخضر زمردي وذهب شامبين دافئ'
            : 'Deep emerald & champagne gold';
      case AppThemeStyle.rose:
        return isArabic
            ? 'وردي لؤلؤي وذهب وردي هادئ'
            : 'Blush pearl & rose gold';
      case AppThemeStyle.lavender:
        return isArabic
            ? 'بنفسجي مخملي وسكون ليلي ناعم'
            : 'Velvet lavender & soft serenity';
      case AppThemeStyle.sapphire:
        return isArabic
            ? 'أزرق ملكي مستوحى من الأندلس'
            : 'Royal Andalusian blue & gold';
    }
  }

  Color get previewPrimary {
    switch (this) {
      case AppThemeStyle.emerald:
        return const Color(0xFF1F3B29);
      case AppThemeStyle.rose:
        return const Color(0xFF7D334D);
      case AppThemeStyle.lavender:
        return const Color(0xFF4B3675);
      case AppThemeStyle.sapphire:
        return const Color(0xFF1B3B5E);
    }
  }

  Color get previewAccent {
    switch (this) {
      case AppThemeStyle.emerald:
        return const Color(0xFFD4AF37);
      case AppThemeStyle.rose:
        return const Color(0xFFD48A9E);
      case AppThemeStyle.lavender:
        return const Color(0xFF9A7FD1);
      case AppThemeStyle.sapphire:
        return const Color(0xFFC9A24B);
    }
  }

  Color get previewBg {
    switch (this) {
      case AppThemeStyle.emerald:
        return const Color(0xFFFAF7F1);
      case AppThemeStyle.rose:
        return const Color(0xFFFDF6F8);
      case AppThemeStyle.lavender:
        return const Color(0xFFF8F6FC);
      case AppThemeStyle.sapphire:
        return const Color(0xFFF4F7FA);
    }
  }
}

/// Dynamic palette ThemeExtension enabling instant switching across all 4 Sakina themes.
class SakinaPalette extends ThemeExtension<SakinaPalette> {
  final Color bg;
  final Color card;
  final Color surface;
  final Color cardElevated;
  final Color primary;
  final Color primaryDark;
  final Color accent;
  final Color accentLight;
  final Color softTint;
  final Color pill;
  final Color border;
  final Color text;
  final Color muted;
  final LinearGradient heroGradient;
  final List<Color> heroScrimColors;
  final bool isDark;
  final AppThemeStyle style;

  const SakinaPalette({
    required this.bg,
    required this.card,
    required this.surface,
    required this.cardElevated,
    required this.primary,
    required this.primaryDark,
    required this.accent,
    required this.accentLight,
    required this.softTint,
    required this.pill,
    required this.border,
    required this.text,
    required this.muted,
    required this.heroGradient,
    required this.heroScrimColors,
    required this.isDark,
    required this.style,
  });

  static SakinaPalette resolve(AppThemeStyle style, {required bool isDark}) {
    switch (style) {
      case AppThemeStyle.emerald:
        if (!isDark) {
          return const SakinaPalette(
            bg: AppColors.warmOffWhite,
            card: AppColors.softCardElevated,
            surface: AppColors.softCardTint,
            cardElevated: AppColors.pastelSand,
            primary: AppColors.deepForestOlive,
            primaryDark: AppColors.deepForestOliveDark,
            accent: AppColors.mutedChampagneGold,
            accentLight: AppColors.goldLight,
            softTint: AppColors.softGoldTint,
            pill: AppColors.pastelSage,
            border: AppColors.goldHairline,
            text: AppColors.darkCharcoal,
            muted: AppColors.mutedOlive,
            heroGradient: AppColors.heroGradient,
            heroScrimColors: [
              Color(0xB8102016),
              Color(0x9E162C1E),
              Color(0xE00E1D14),
            ],
            isDark: false,
            style: AppThemeStyle.emerald,
          );
        }
        return const SakinaPalette(
          bg: AppColors.nightBg,
          card: AppColors.nightCard,
          surface: AppColors.nightSurface,
          cardElevated: AppColors.nightCardElevated,
          primary: AppColors.goldLight,
          primaryDark: AppColors.deepForestOliveDark,
          accent: AppColors.mutedChampagneGold,
          accentLight: AppColors.goldLight,
          softTint: AppColors.softGoldTint,
          pill: Color(0xFF284833),
          border: AppColors.goldHairline,
          text: AppColors.nightText,
          muted: AppColors.nightMuted,
          heroGradient: AppColors.heroGradient,
          heroScrimColors: [
            Color(0xB8102016),
            Color(0x9E162C1E),
            Color(0xE00E1D14),
          ],
          isDark: true,
          style: AppThemeStyle.emerald,
        );

      case AppThemeStyle.rose:
        if (!isDark) {
          return const SakinaPalette(
            bg: Color(0xFFFDF6F8),
            card: Color(0xFFFFFCFD),
            surface: Color(0xFFF9EAEF),
            cardElevated: Color(0xFFFBEFF3),
            primary: Color(0xFF7D334D),
            primaryDark: Color(0xFF4E1B2E),
            accent: Color(0xFFD48A9E),
            accentLight: Color(0xFFF3B7C8),
            softTint: Color(0x24D48A9E),
            pill: Color(0xFFF7DDE6),
            border: Color(0x55D48A9E),
            text: Color(0xFF2D1820),
            muted: Color(0xFF7C5C68),
            heroGradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [Color(0xFF782F4A), Color(0xFF5B2036), Color(0xFF3E1324)],
            ),
            heroScrimColors: [
              Color(0xB83B1525),
              Color(0x9E4D1D31),
              Color(0xE0240C16),
            ],
            isDark: false,
            style: AppThemeStyle.rose,
          );
        }
        return const SakinaPalette(
          bg: Color(0xFF1A1015),
          card: Color(0xFF261820),
          surface: Color(0xFF20131B),
          cardElevated: Color(0xFF32202B),
          primary: Color(0xFFF3B7C8),
          primaryDark: Color(0xFF2B121C),
          accent: Color(0xFFE39BB0),
          accentLight: Color(0xFFF6C8D6),
          softTint: Color(0x26E39BB0),
          pill: Color(0xFF3A222E),
          border: Color(0x55E39BB0),
          text: Color(0xFFFBF1F4),
          muted: Color(0xFFC3A6B0),
          heroGradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFF5E233A), Color(0xFF3E1626), Color(0xFF240B15)],
          ),
          heroScrimColors: [
            Color(0xC22D0F1C),
            Color(0xA63C1526),
            Color(0xE81A0911),
          ],
          isDark: true,
          style: AppThemeStyle.rose,
        );

      case AppThemeStyle.lavender:
        if (!isDark) {
          return const SakinaPalette(
            bg: Color(0xFFF8F6FC),
            card: Color(0xFFFEFFFE),
            surface: Color(0xFFEFEBF8),
            cardElevated: Color(0xFFF4F0FB),
            primary: Color(0xFF4B3675),
            primaryDark: Color(0xFF2E1F4D),
            accent: Color(0xFF9A7FD1),
            accentLight: Color(0xFFD7C4F7),
            softTint: Color(0x229A7FD1),
            pill: Color(0xFFE8E1F8),
            border: Color(0x559A7FD1),
            text: Color(0xFF201A2E),
            muted: Color(0xFF675D7D),
            heroGradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [Color(0xFF533B82), Color(0xFF3D2963), Color(0xFF271942)],
            ),
            heroScrimColors: [
              Color(0xB822173B),
              Color(0x9E302052),
              Color(0xE0160E29),
            ],
            isDark: false,
            style: AppThemeStyle.lavender,
          );
        }
        return const SakinaPalette(
          bg: Color(0xFF14111E),
          card: Color(0xFF1E1A2C),
          surface: Color(0xFF191525),
          cardElevated: Color(0xFF28233A),
          primary: Color(0xFFD9C5FA),
          primaryDark: Color(0xFF1D152E),
          accent: Color(0xFFB89CE8),
          accentLight: Color(0xFFE2D4FC),
          softTint: Color(0x24B89CE8),
          pill: Color(0xFF2F2845),
          border: Color(0x55B89CE8),
          text: Color(0xFFF5F2FB),
          muted: Color(0xFFB2AAC8),
          heroGradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFF432F69), Color(0xFF2D1F49), Color(0xFF1A122C)],
          ),
          heroScrimColors: [
            Color(0xC21A122E),
            Color(0xA6261B42),
            Color(0xE8110B1F),
          ],
          isDark: true,
          style: AppThemeStyle.lavender,
        );

      case AppThemeStyle.sapphire:
        if (!isDark) {
          return const SakinaPalette(
            bg: Color(0xFFF4F7FA),
            card: Color(0xFFFDFEFF),
            surface: Color(0xFFE9EFF6),
            cardElevated: Color(0xFFF0F5FA),
            primary: Color(0xFF1B3B5E),
            primaryDark: Color(0xFF10253D),
            accent: Color(0xFFC9A24B),
            accentLight: Color(0xFFE6C868),
            softTint: Color(0x22C9A24B),
            pill: Color(0xFFDCE8F4),
            border: Color(0x50C5A059),
            text: Color(0xFF182330),
            muted: Color(0xFF56687A),
            heroGradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [Color(0xFF224B78), Color(0xFF173557), Color(0xFF0F233B)],
            ),
            heroScrimColors: [
              Color(0xB80E2238),
              Color(0x9E16314F),
              Color(0xE00B1829),
            ],
            isDark: false,
            style: AppThemeStyle.sapphire,
          );
        }
        return const SakinaPalette(
          bg: Color(0xFF0E1621),
          card: Color(0xFF162232),
          surface: Color(0xFF121C2A),
          cardElevated: Color(0xFF1D2C40),
          primary: Color(0xFFE6C868),
          primaryDark: Color(0xFF0E1A29),
          accent: Color(0xFF7AA8DB),
          accentLight: Color(0xFFA8C9EE),
          softTint: Color(0x227AA8DB),
          pill: Color(0xFF203248),
          border: Color(0x4FC5A059),
          text: Color(0xFFEEF3F9),
          muted: Color(0xFF9FB0C4),
          heroGradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFF1D3F66), Color(0xFF132A45), Color(0xFF0B1A2C)],
          ),
          heroScrimColors: [
            Color(0xC20B192B),
            Color(0xA6122740),
            Color(0xE8081220),
          ],
          isDark: true,
          style: AppThemeStyle.sapphire,
        );
    }
  }

  @override
  SakinaPalette copyWith({
    Color? bg,
    Color? card,
    Color? surface,
    Color? cardElevated,
    Color? primary,
    Color? primaryDark,
    Color? accent,
    Color? accentLight,
    Color? softTint,
    Color? pill,
    Color? border,
    Color? text,
    Color? muted,
    LinearGradient? heroGradient,
    List<Color>? heroScrimColors,
    bool? isDark,
    AppThemeStyle? style,
  }) {
    return SakinaPalette(
      bg: bg ?? this.bg,
      card: card ?? this.card,
      surface: surface ?? this.surface,
      cardElevated: cardElevated ?? this.cardElevated,
      primary: primary ?? this.primary,
      primaryDark: primaryDark ?? this.primaryDark,
      accent: accent ?? this.accent,
      accentLight: accentLight ?? this.accentLight,
      softTint: softTint ?? this.softTint,
      pill: pill ?? this.pill,
      border: border ?? this.border,
      text: text ?? this.text,
      muted: muted ?? this.muted,
      heroGradient: heroGradient ?? this.heroGradient,
      heroScrimColors: heroScrimColors ?? this.heroScrimColors,
      isDark: isDark ?? this.isDark,
      style: style ?? this.style,
    );
  }

  @override
  SakinaPalette lerp(ThemeExtension<SakinaPalette>? other, double t) {
    if (other is! SakinaPalette) return this;
    return SakinaPalette(
      bg: Color.lerp(bg, other.bg, t)!,
      card: Color.lerp(card, other.card, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      cardElevated: Color.lerp(cardElevated, other.cardElevated, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      primaryDark: Color.lerp(primaryDark, other.primaryDark, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentLight: Color.lerp(accentLight, other.accentLight, t)!,
      softTint: Color.lerp(softTint, other.softTint, t)!,
      pill: Color.lerp(pill, other.pill, t)!,
      border: Color.lerp(border, other.border, t)!,
      text: Color.lerp(text, other.text, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      heroGradient: t < 0.5 ? heroGradient : other.heroGradient,
      heroScrimColors: t < 0.5 ? heroScrimColors : other.heroScrimColors,
      isDark: t < 0.5 ? isDark : other.isDark,
      style: t < 0.5 ? style : other.style,
    );
  }
}

extension SakinaThemeContext on BuildContext {
  SakinaPalette get palette =>
      Theme.of(this).extension<SakinaPalette>() ??
      SakinaPalette.resolve(
        AppThemeStyle.emerald,
        isDark: Theme.of(this).brightness == Brightness.dark,
      );
}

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
      fontFamily: 'KFGQPCHafs',
      fontFamilyFallback: const ['Amiri'],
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

  static ThemeData buildLightTheme({
    required bool isArabic,
    AppThemeStyle style = AppThemeStyle.emerald,
  }) {
    final palette = SakinaPalette.resolve(style, isDark: false);
    final fontFamily = isArabic ? 'Tajawal' : 'Inter';
    final baseTextTheme = ThemeData.light().textTheme.apply(
          fontFamily: fontFamily,
          bodyColor: palette.text,
          displayColor: palette.text,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: palette.bg,
      extensions: [palette],
      colorScheme: ColorScheme.light(
        primary: palette.primary,
        onPrimary: AppColors.pureWhite,
        secondary: palette.accent,
        onSecondary: palette.text,
        tertiary: palette.accent,
        surface: palette.bg,
        onSurface: palette.text,
        surfaceContainerHighest: palette.surface,
        outline: palette.border,
      ),
      textTheme: baseTextTheme.copyWith(
        headlineLarge: baseTextTheme.headlineLarge?.copyWith(
          fontWeight: FontWeight.w800,
          color: palette.primary,
        ),
        headlineMedium: baseTextTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: palette.primary,
        ),
        titleLarge: baseTextTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: palette.text,
        ),
        titleMedium: baseTextTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: palette.text,
        ),
        bodyMedium: baseTextTheme.bodyMedium?.copyWith(
          color: palette.text,
          height: 1.5,
        ),
        bodySmall: baseTextTheme.bodySmall?.copyWith(
          color: palette.muted,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: palette.bg,
        foregroundColor: palette.primary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
      ),
      cardTheme: CardThemeData(
        color: palette.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: palette.border, width: 0.8),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: palette.border,
        thickness: 0.8,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.primary,
        contentTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: AppColors.pureWhite,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        behavior: SnackBarBehavior.floating,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.bg,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
    );
  }

  static ThemeData buildDarkTheme({
    required bool isArabic,
    AppThemeStyle style = AppThemeStyle.emerald,
  }) {
    final palette = SakinaPalette.resolve(style, isDark: true);
    final fontFamily = isArabic ? 'Tajawal' : 'Inter';
    final baseTextTheme = ThemeData.dark().textTheme.apply(
          fontFamily: fontFamily,
          bodyColor: palette.text,
          displayColor: palette.text,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: palette.bg,
      extensions: [palette],
      colorScheme: ColorScheme.dark(
        primary: palette.primary,
        onPrimary: palette.primaryDark,
        secondary: palette.accent,
        onSecondary: palette.primaryDark,
        tertiary: palette.accentLight,
        surface: palette.card,
        onSurface: palette.text,
        surfaceContainerHighest: palette.cardElevated,
        outline: palette.border,
      ),
      textTheme: baseTextTheme.copyWith(
        headlineLarge: baseTextTheme.headlineLarge?.copyWith(
          fontWeight: FontWeight.w800,
          color: palette.primary,
        ),
        headlineMedium: baseTextTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: palette.primary,
        ),
        titleLarge: baseTextTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: palette.text,
        ),
        titleMedium: baseTextTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: palette.text,
        ),
        bodyMedium: baseTextTheme.bodyMedium?.copyWith(
          color: palette.text,
          height: 1.5,
        ),
        bodySmall: baseTextTheme.bodySmall?.copyWith(
          color: palette.muted,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: palette.bg,
        foregroundColor: palette.primary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
      ),
      cardTheme: CardThemeData(
        color: palette.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: palette.border, width: 0.8),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: palette.border,
        thickness: 0.8,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.cardElevated,
        contentTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: palette.text,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        behavior: SnackBarBehavior.floating,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.card,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
    );
  }
}
