import 'package:material_ui/material_ui.dart';

/// Sakina luxury brand color palette harmonized with the user's reference design.
class AppColors {
  AppColors._();

  // Primary — Deep Emerald Forest & Calm Sage
  static const Color deepForestOlive = Color(0xFF1F3B29);
  static const Color deepForestOliveDark = Color(0xFF162A1D);
  static const Color deepForestOliveMid = Color(0xFF284833);
  static const Color calmSageGreen = Color(0xFF466A53);
  static const Color sageLight = Color(0xFF6B8E78);

  // Secondary / Accents — Muted Warm Champagne Gold
  static const Color mutedChampagneGold = Color(0xFFD4AF37);
  static const Color sandWarmGold = Color(0xFFC5A059);
  static const Color goldLight = Color(0xFFE6C868);
  static const Color softGoldTint = Color(0x22C5A059);
  static const Color goldHairline = Color(0x4FC5A059);

  // Backgrounds — Warm Ivory & Soft Sand
  static const Color warmOffWhite = Color(0xFFFAF7F1);
  static const Color softCardTint = Color(0xFFF3EFE6);
  static const Color softCardElevated = Color(0xFFFFFDF9);
  static const Color softSand = Color(0xFFE6DEC9);
  static const Color pastelSage = Color(0xFFE1EAE3);
  static const Color pastelSand = Color(0xFFEFE8D8);

  // Text
  static const Color darkCharcoal = Color(0xFF1F2A22);
  static const Color mutedOlive = Color(0xFF5A6B5E);
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color whiteMuted = Color(0xCCFDFBF7);

  // Night Reading Mode & Full-App Dark Mode Palette
  static const Color nightBg = Color(0xFF121C16);
  static const Color nightSurface = Color(0xFF16231B);
  static const Color nightCard = Color(0xFF1B2920);
  static const Color nightCardElevated = Color(0xFF213328);
  static const Color nightChipSage = Color(0xFF1D3125);
  static const Color nightChipSand = Color(0xFF272C21);
  static const Color nightText = Color(0xFFF5EFE2);
  static const Color nightMuted = Color(0xFFA7B5AB);

  // Status
  static const Color successEmerald = Color(0xFF2F6F4E);
  static const Color warningAmber = Color(0xFFC58B2A);

  // Gradients
  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [
      Color(0xFF2B4B36),
      Color(0xFF1F3B29),
      Color(0xFF162A1D),
    ],
  );

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFEBD082),
      Color(0xFFC5A059),
      Color(0xFFA6803A),
    ],
  );

  static const LinearGradient buttonGoldGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFE8CA79),
      Color(0xFFC5A059),
    ],
  );

  static const LinearGradient softCreamGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFFAF7F1),
      Color(0xFFF3EFE6),
    ],
  );
}
