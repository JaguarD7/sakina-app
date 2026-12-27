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

  Color _tileTint(int index) {
    return (index == 0 || index == 3 || index == 4)
        ? AppColors.pastelSand
        : AppColors.pastelSage;
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final isAr = settings.isArabic;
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
                      style: const TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: AppColors.deepForestOlive,
                      ),
                    ),
                    Text(
                      isAr
                          ? 'من حصن المسلم وصحيحي البخاري ومسلم'
                          : 'Verified from Hisn al-Muslim, Bukhari & Muslim',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.mutedOlive,
                      ),
                    ),
                  ],
                ),
              ),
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

          // 2-Column Soft Pastel Sage & Sand Category Grid (matching reference!)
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
              final tint = _tileTint(index);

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
                        color: AppColors.sandWarmGold.withValues(alpha: 0.35),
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
                                  ? AppColors.sandWarmGold
                                  : AppColors.calmSageGreen,
                            ),
                            Text(
                              isAr
                                  ? '${ArabicUtils.formatInt(pct)}٪'
                                  : '$pct%',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: pct == 100
                                    ? AppColors.successEmerald
                                    : AppColors.mutedOlive,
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
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.deepForestOlive,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: athkar.categoryProgress(category.id),
                            minHeight: 4,
                            backgroundColor:
                                AppColors.deepForestOlive.withValues(alpha: 0.10),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              pct == 100
                                  ? AppColors.successEmerald
                                  : AppColors.sandWarmGold,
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

          // Interactive Inline Digital Tasbih Widget Card (matching reference!)
          SakinaCard(
            color: AppColors.softCardElevated,
            borderRadius: 22,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.touch_app_rounded,
                      size: 18,
                      color: AppColors.sandWarmGold,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isAr ? 'المسبحة الإلكترونية' : 'Digital Tasbih',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.deepForestOlive,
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
                      icon: const Icon(
                        Icons.refresh_rounded,
                        size: 19,
                        color: AppColors.mutedOlive,
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: isAr ? 'شاشة كاملة' : 'Full Screen',
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const TasbihScreen()),
                      ),
                      icon: const Icon(
                        Icons.open_in_full_rounded,
                        size: 18,
                        color: AppColors.deepForestOlive,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  isAr
                      ? '${ArabicUtils.formatInt(athkar.tasbihCount)} / ${ArabicUtils.formatInt(target)}'
                      : '${athkar.tasbihCount} / $target',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.deepForestOlive,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isAr
                      ? athkar.activePreset.phraseAr
                      : athkar.activePreset.phraseEn,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 16,
                    color: AppColors.mutedOlive,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.deepForestOlive,
                        foregroundColor: AppColors.warmOffWhite,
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
                          backgroundColor: AppColors.softSand,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.sandWarmGold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
