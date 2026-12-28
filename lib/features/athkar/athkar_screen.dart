import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../data/models/athkar_models.dart';
import '../../data/repositories/athkar_repository.dart';
import '../../providers/athkar_provider.dart';
import '../../providers/settings_provider.dart';
import '../spiritual/names_of_allah_screen.dart';
import '../spiritual/ruqyah_screen.dart';
import 'athkar_category_screen.dart';
import 'tasbih_screen.dart';

class AthkarScreen extends StatelessWidget {
  const AthkarScreen({super.key});

  IconData _iconFor(String key) {
    switch (key) {
      case 'morning':
        return Icons.wb_sunny_rounded;
      case 'evening':
        return Icons.nights_stay_rounded;
      case 'prayer':
        return Icons.mosque_rounded;
      case 'sleep':
        return Icons.bedtime_rounded;
      case 'quran':
        return Icons.menu_book_rounded;
      case 'dua':
        return Icons.volunteer_activism_rounded;
      default:
        return Icons.spa_rounded;
    }
  }

  Color _tileTint(int index, bool isDark) {
    if (isDark) {
      return (index == 0 || index == 3 || index == 4)
          ? AppColors.nightChipSand
          : AppColors.nightChipSage;
    }
    return (index == 0 || index == 3 || index == 4)
        ? AppColors.pastelSand
        : AppColors.pastelSage;
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final isAr = settings.isArabic;
    final isDark = settings.isDarkMode;
    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final textColor = isDark ? AppColors.nightText : AppColors.deepForestOlive;
    final mutedColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;
    final athkar = context.watch<AthkarProvider>();
    final target = athkar.tasbihTarget > 0 ? athkar.tasbihTarget : 33;
    final tasbihProgress =
        ((athkar.tasbihCount % target) / target).clamp(0.0, 1.0);
    final displayProgress =
        (athkar.tasbihCount > 0 && athkar.tasbihCount % target == 0)
            ? 1.0
            : tasbihProgress;

    return SafeArea(
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr ? 'الأذكار والأدعية' : 'Athkar & Duas',
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: titleColor,
                      ),
                    ),
                    Text(
                      isAr
                          ? 'من حصن المسلم وصحيحي البخاري ومسلم'
                          : 'Verified from Hisn al-Muslim, Bukhari & Muslim',
                      style: TextStyle(
                        fontSize: 12,
                        color: mutedColor,
                      ),
                    ),
                  ],
                ),
              ),
              DarkModeToggleButton(
                isDark: isDark,
                tooltip: isAr ? 'الوضع الليلي' : 'Dark Mode',
                onToggle: settings.toggleDarkMode,
              ),
              const SizedBox(width: 6),
              LanguageTogglePill(
                isArabic: isAr,
                onToggle: () async {
                  await settings.setLanguage(isAr ? 'en' : 'ar');
                  await athkar.syncWidgetNow();
                },
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 2-Column Soft Pastel Sage & Sand Category Grid (dark emerald tinted in Dark Mode)
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.18,
            ),
            itemCount: AthkarRepository.categories.length,
            itemBuilder: (context, index) {
              final DhikrCategory category = AthkarRepository.categories[index];
              final pct = athkar.categoryPercent(category.id);
              final tint = _tileTint(index, isDark);

              return Material(
                color: tint,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AthkarCategoryScreen(category: category),
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.sandWarmGold
                            .withValues(alpha: isDark ? 0.28 : 0.35),
                        width: 0.9,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const SizedBox(width: 24),
                            Icon(
                              _iconFor(category.iconKey),
                              size: 32,
                              color: index.isEven
                                  ? (isDark
                                      ? AppColors.goldLight
                                      : AppColors.sandWarmGold)
                                  : (isDark
                                      ? AppColors.sageLight
                                      : AppColors.calmSageGreen),
                            ),
                            Text(
                              isAr
                                  ? '${ArabicUtils.formatInt(pct)}٪'
                                  : '$pct%',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: pct == 100
                                    ? (isDark
                                        ? const Color(0xFF7BE0A2)
                                        : AppColors.successEmerald)
                                    : mutedColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          category.title(isArabic: isAr),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: athkar.categoryProgress(category.id),
                            minHeight: 4,
                            backgroundColor: isDark
                                ? Colors.white.withValues(alpha: 0.12)
                                : AppColors.deepForestOlive
                                    .withValues(alpha: 0.10),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              pct == 100
                                  ? (isDark
                                      ? const Color(0xFF7BE0A2)
                                      : AppColors.successEmerald)
                                  : (isDark
                                      ? AppColors.goldLight
                                      : AppColors.sandWarmGold),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 18),

          // Interactive Inline Digital Tasbih Widget Card
          SakinaCard(
            borderRadius: 22,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.touch_app_rounded,
                      size: 18,
                      color: isDark
                          ? AppColors.goldLight
                          : AppColors.sandWarmGold,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isAr ? 'التسبيح' : 'Tasbih',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: textColor,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: isAr ? 'تصفير' : 'Reset',
                      onPressed: () {
                        HapticFeedback.mediumImpact();
                        athkar.resetTasbih();
                      },
                      icon: Icon(
                        Icons.refresh_rounded,
                        size: 19,
                        color: mutedColor,
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: isAr ? 'شاشة كاملة' : 'Full Screen',
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const TasbihScreen()),
                      ),
                      icon: Icon(
                        Icons.open_in_full_rounded,
                        size: 18,
                        color: titleColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  isAr
                      ? '${ArabicUtils.formatInt(athkar.tasbihCount)} / ${ArabicUtils.formatInt(target)}'
                      : '${athkar.tasbihCount} / $target',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: titleColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isAr
                      ? athkar.activePreset.phraseAr
                      : athkar.activePreset.phraseEn,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 16,
                    color: mutedColor,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: isDark
                            ? AppColors.goldLight
                            : AppColors.deepForestOlive,
                        foregroundColor: isDark
                            ? AppColors.deepForestOliveDark
                            : AppColors.warmOffWhite,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 22, vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () async {
                        if (settings.tasbihHapticsEnabled) {
                          HapticFeedback.lightImpact();
                        }
                        if (settings.tasbihSoundEnabled) {
                          SystemSound.play(SystemSoundType.click);
                        }
                        final hit = await athkar.incrementTasbih();
                        if (hit && settings.tasbihHapticsEnabled) {
                          HapticFeedback.heavyImpact();
                        }
                      },
                      child: Text(
                        isAr ? 'سبّح' : 'Count',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: displayProgress,
                          minHeight: 7,
                          backgroundColor: isDark
                              ? Colors.white.withValues(alpha: 0.12)
                              : AppColors.softSand,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            isDark
                                ? AppColors.goldLight
                                : AppColors.sandWarmGold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: SakinaCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  borderRadius: 18,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const RuqyahScreen(),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.shield_outlined,
                        color: titleColor,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isAr ? 'الرقية الشرعية' : 'Ruqyah',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: textColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SakinaCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  borderRadius: 18,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const NamesOfAllahScreen(),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        color: isDark
                            ? AppColors.goldLight
                            : AppColors.sandWarmGold,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isAr ? 'أسماء الله الحسنى' : '99 Names',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: textColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
