import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../data/models/spiritual_models.dart';
import '../../providers/quran_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/spiritual_provider.dart';
import '../quran/surah_reader_screen.dart';

class KhatmahScreen extends StatelessWidget {
  const KhatmahScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final spiritual = context.watch<SpiritualProvider>();
    final quran = context.watch<QuranProvider>();
    final isAr = settings.isArabic;
    final isDark = settings.isDarkMode;
    final plan = spiritual.khatmahPlan;

    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final textColor = isDark ? AppColors.nightText : AppColors.darkCharcoal;
    final mutedColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;
    final accentGold = isDark ? AppColors.goldLight : AppColors.sandWarmGold;

    final finish = plan.expectedFinishDate;
    final finishStr = ArabicUtils.formatGregorianDate(finish, isArabic: isAr);
    final currentPageClamped =
        plan.currentPage.clamp(1, KhatmahPlan.totalMushafPages);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isAr ? 'خطّة الختمة' : 'Khatmah Planner',
          style: TextStyle(
            fontFamily: 'Amiri',
            fontWeight: FontWeight.w700,
            color: titleColor,
          ),
        ),
        actions: [
          DarkModeToggleButton(
            isDark: isDark,
            tooltip: isAr ? 'الوضع الليلي' : 'Dark Mode',
            onToggle: settings.toggleDarkMode,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 32),
        children: [
          // Hero progress card
          SakinaCard(
            gradient: AppColors.heroGradient,
            showArabesque: true,
            padding: const EdgeInsets.all(20),
            borderRadius: 24,
            child: Column(
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 86,
                      height: 86,
                      child: CustomPaint(
                        painter: _RingPainter(
                          progress: plan.progress,
                          track: Colors.white.withValues(alpha: 0.16),
                          fill: AppColors.goldLight,
                        ),
                        child: Center(
                          child: Text(
                            isAr
                                ? '${ArabicUtils.formatInt(plan.progressPercent)}٪'
                                : '${plan.progressPercent}%',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppColors.pureWhite,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            plan.isCompleted
                                ? (isAr
                                    ? 'مبارك! أتممت الختمة'
                                    : 'Mubarak! Khatmah Complete')
                                : (isAr
                                    ? 'الصفحة ${ArabicUtils.formatInt(currentPageClamped)} من ٦٠٤'
                                    : 'Page $currentPageClamped of 604'),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.pureWhite,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            plan.splitByPrayer
                                ? (isAr
                                    ? 'وردك: ${ArabicUtils.formatInt(plan.pagesPerPrayer)} صفحات بعد كل صلاة'
                                    : 'Target: ${plan.pagesPerPrayer} pages after each prayer')
                                : (isAr
                                    ? 'وردك اليومي: ${ArabicUtils.formatInt(plan.pagesPerDay)} صفحة'
                                    : 'Daily target: ${plan.pagesPerDay} pages'),
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.goldLight,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isAr
                                ? 'الختم المتوقع: $finishStr'
                                : 'Est. finish: $finishStr',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.warmOffWhite
                                  .withValues(alpha: 0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _MiniStat(
                      label: isAr ? 'المتبقي' : 'Remaining',
                      value: isAr
                          ? '${ArabicUtils.formatInt(plan.remainingPages)} ص'
                          : '${plan.remainingPages} p',
                    ),
                    _MiniStat(
                      label: isAr ? 'سلسلة الأيام' : 'Streak',
                      value: isAr
                          ? '${ArabicUtils.formatInt(plan.streakDays)} يوم'
                          : '${plan.streakDays} d',
                    ),
                    _MiniStat(
                      label: isAr ? 'قراءة اليوم' : 'Today',
                      value: isAr
                          ? '${ArabicUtils.formatInt(plan.todayPagesRead)} ص'
                          : '${plan.todayPagesRead} p',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.mutedChampagneGold,
                      foregroundColor: AppColors.deepForestOliveDark,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () {
                      final pageItems = quran.ayahsOnPage(currentPageClamped);
                      final surah = pageItems.isNotEmpty
                          ? pageItems.first.surah
                          : quran.surahByNumber(1);
                      if (surah == null) return;
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => SurahReaderScreen(
                            surah: surah,
                            initialPage: currentPageClamped,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.menu_book_rounded, size: 20),
                    label: Text(
                      isAr
                          ? 'متابعة القراءة (صفحة ${ArabicUtils.formatInt(currentPageClamped)})'
                          : 'Continue Reading (Page $currentPageClamped)',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Quick Progress Actions
          Text(
            isAr ? 'تحديث التقدم بسرعة' : 'Quick Progress',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: titleColor,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _QuickStepBtn(
                  label: isAr ? '+١ صفحة' : '+1 page',
                  isDark: isDark,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    spiritual.advanceKhatmahPages(1);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickStepBtn(
                  label: isAr
                      ? '+${ArabicUtils.formatInt(plan.pagesPerPrayer)} (صلاة)'
                      : '+${plan.pagesPerPrayer} (Prayer)',
                  isDark: isDark,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    spiritual.advanceKhatmahPages(plan.pagesPerPrayer);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickStepBtn(
                  label: isAr ? '+ورد اليوم' : '+Daily Wird',
                  isDark: isDark,
                  highlighted: true,
                  onTap: () {
                    HapticFeedback.mediumImpact();
                    spiritual.advanceKhatmahPages(plan.pagesPerDay);
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // Plan Configuration
          SakinaCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? 'مدة الختمة المستهدفة' : 'Target Completion Duration',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [15, 30, 60, 90].map((d) {
                    final selected = plan.targetDays == d;
                    return ChoiceChip(
                      showCheckmark: false,
                      label: Text(
                        isAr ? '${ArabicUtils.formatInt(d)} يوم' : '$d days',
                      ),
                      selected: selected,
                      selectedColor: isDark
                          ? AppColors.goldLight
                          : AppColors.deepForestOlive,
                      backgroundColor: isDark
                          ? AppColors.nightSurface
                          : AppColors.softCardTint,
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? (isDark
                                ? AppColors.deepForestOliveDark
                                : AppColors.goldLight)
                            : textColor,
                      ),
                      onSelected: (_) => spiritual.setKhatmahTargetDays(d),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    isAr
                        ? 'تقسيم الورد بعد كل صلاة'
                        : 'Split target across 5 prayers',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                  subtitle: Text(
                    isAr
                        ? '${ArabicUtils.formatInt(plan.pagesPerPrayer)} صفحات تقريباً بعد كل فرض'
                        : 'About ${plan.pagesPerPrayer} pages after each Fard prayer',
                    style: TextStyle(fontSize: 12, color: mutedColor),
                  ),
                  activeThumbColor: accentGold,
                  value: plan.splitByPrayer,
                  onChanged: spiritual.setKhatmahSplitByPrayer,
                ),
                const Divider(),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: titleColor,
                      side: const BorderSide(color: AppColors.sandWarmGold),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      spiritual.startNewKhatmah(
                        targetDays: plan.targetDays,
                        splitByPrayer: plan.splitByPrayer,
                      );
                    },
                    icon: const Icon(Icons.restart_alt_rounded, size: 19),
                    label: Text(
                      isAr ? 'بدء ختمة جديدة من الصفحة ١' : 'Start New Khatmah',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;

  const _MiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.goldLight,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                color: AppColors.warmOffWhite.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickStepBtn extends StatelessWidget {
  final String label;
  final bool isDark;
  final bool highlighted;
  final VoidCallback onTap;

  const _QuickStepBtn({
    required this.label,
    required this.isDark,
    this.highlighted = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = highlighted
        ? (isDark ? AppColors.goldLight : AppColors.deepForestOlive)
        : (isDark ? AppColors.nightCard : AppColors.softCardElevated);
    final fg = highlighted
        ? (isDark ? AppColors.deepForestOliveDark : AppColors.goldLight)
        : (isDark ? AppColors.goldLight : AppColors.deepForestOlive);
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.goldHairline, width: 0.8),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.2,
              fontWeight: FontWeight.w800,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color track;
  final Color fill;

  const _RingPainter({
    required this.progress,
    required this.track,
    required this.fill,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2 - 5;
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6,
    );
    final sweep = 2 * math.pi * progress.clamp(0.0, 1.0);
    if (sweep > 0.01) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r),
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..color = fill
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.5
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress || old.track != track || old.fill != fill;
}
