import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../data/models/prayer_models.dart';
import '../../data/models/quran_models.dart';
import '../../data/repositories/athkar_repository.dart';
import '../../providers/athkar_provider.dart';
import '../../providers/prayer_provider.dart';
import '../../providers/quran_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/update_provider.dart';
import '../athkar/athkar_category_screen.dart';
import '../athkar/tasbih_screen.dart';
import '../quran/surah_reader_screen.dart';

class HomeScreen extends StatefulWidget {
  final ValueChanged<int> onNavigateTab;

  const HomeScreen({super.key, required this.onNavigateTab});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breathController;

  @override
  void initState() {
    super.initState();
    _breathController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _breathController.dispose();
    super.dispose();
  }

  IconData _prayerIcon(PrayerName name) {
    switch (name) {
      case PrayerName.fajr:
        return Icons.wb_twilight_rounded;
      case PrayerName.sunrise:
        return Icons.wb_sunny_outlined;
      case PrayerName.dhuhr:
        return Icons.wb_sunny_rounded;
      case PrayerName.asr:
        return Icons.light_mode_rounded;
      case PrayerName.maghrib:
        return Icons.nights_stay_outlined;
      case PrayerName.isha:
        return Icons.nights_stay_rounded;
    }
  }

  Future<void> _toggleLanguage(
    SettingsProvider settings,
    PrayerProvider prayer,
    QuranProvider quran,
    AthkarProvider athkar,
  ) async {
    await settings.setLanguage(settings.isArabic ? 'en' : 'ar');
    await Future.wait([
      prayer.syncWidgetNow(),
      quran.syncDailyAyahWidget(),
      athkar.syncWidgetNow(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final prayer = context.watch<PrayerProvider>();
    final quran = context.watch<QuranProvider>();
    final athkar = context.watch<AthkarProvider>();
    final updater = context.watch<UpdateProvider>();
    final isAr = settings.isArabic;
    final isDark = settings.isDarkMode;

    final next = prayer.nextPrayer;
    final remaining = prayer.remainingToNext;
    final progress = prayer.progressToNext;
    final dailyAyah = quran.dailyAyah;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        children: [
          // 1. Curved Deep Emerald Header with Mosque Watermark & Glass Next Prayer Card
          _buildCurvedHeader(
            context,
            settings,
            prayer,
            quran,
            athkar,
            next,
            remaining,
            progress,
            isAr,
            isDark,
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Column(
              children: [
                if (updater.showBanner && updater.latestRelease != null) ...[
                  _buildUpdateBanner(updater, isAr, isDark),
                  const SizedBox(height: 12),
                ],
                // 2. 6-Column Compact Prayer Times Bar with Sand-Gold Active Highlight
                _buildCompactPrayerBar(prayer, next.name, isAr, isDark),
                const SizedBox(height: 16),

                // 3. Ornamental Double-Line Corner-Bracket Framed "آية اليوم" Card
                _buildOrnamentalDailyAyahCard(
                    context, quran, dailyAyah, isAr, isDark),
                const SizedBox(height: 14),

                // 4. Clean "الورد اليومي" Progress Ring Card
                _buildDailyWirdCard(context, athkar, isAr, isDark),
                const SizedBox(height: 14),

                // 5. Compact Quick Shortcuts (Morning, Tasbih, Continue Reading)
                _buildQuickShortcuts(context, quran, isAr, isDark),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpdateBanner(UpdateProvider updater, bool isAr, bool isDark) {
    final release = updater.latestRelease!;
    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final subColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;
    return SakinaCard(
      color: isDark ? AppColors.nightCardElevated : AppColors.pastelSand,
      borderRadius: 18,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.system_update_rounded,
                color: titleColor,
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr
                          ? 'تحديث جديد متوفر (${release.versionName})'
                          : 'Update Available (${release.versionName})',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: titleColor,
                      ),
                    ),
                    Text(
                      isAr ? release.changelogAr : release.changelogEn,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: subColor,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: updater.dismissBanner,
                icon: Icon(Icons.close_rounded, size: 18, color: subColor),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (updater.isDownloading) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: updater.downloadProgress / 100.0,
                minHeight: 6,
                backgroundColor: isDark
                    ? Colors.white.withValues(alpha: 0.14)
                    : Colors.white.withValues(alpha: 0.6),
                valueColor: AlwaysStoppedAnimation<Color>(
                  isDark ? AppColors.goldLight : AppColors.deepForestOlive,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isAr
                  ? 'جارٍ التنزيل ${ArabicUtils.formatInt(updater.downloadProgress)}٪'
                  : 'Downloading ${updater.downloadProgress}%',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: titleColor,
              ),
            ),
          ] else
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor:
                    isDark ? AppColors.goldLight : AppColors.deepForestOlive,
                foregroundColor:
                    isDark ? AppColors.deepForestOliveDark : AppColors.goldLight,
                padding: const EdgeInsets.symmetric(vertical: 9),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: updater.startUpdate,
              icon: const Icon(Icons.download_rounded, size: 18),
              label: Text(
                isAr ? 'تحديث الآن' : 'Update Now',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCurvedHeader(
    BuildContext context,
    SettingsProvider settings,
    PrayerProvider prayer,
    QuranProvider quran,
    AthkarProvider athkar,
    PrayerTimeEntry next,
    Duration remaining,
    double progress,
    bool isAr,
    bool isDark,
  ) {
    final remText = isAr
        ? 'باقي ${ArabicUtils.formatRemainingDuration(remaining, isArabic: true)} • ${ArabicUtils.formatTime(next.time, isArabic: true)}'
        : 'In ${ArabicUtils.formatRemainingDuration(remaining, isArabic: false)} • ${ArabicUtils.formatTime(next.time, isArabic: false)}';

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
        boxShadow: [
          BoxShadow(
            color: Color(0x281F3B29),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
        child: Stack(
          children: [
            // Subtle arabesque pattern overlay
            const Positioned.fill(
              child: CustomPaint(
                painter: ArabesquePatternPainter(
                  color: Color(0x10D4AF37),
                  cellSize: 58,
                ),
              ),
            ),
            // Mosque dome & minarets silhouette watermark
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 130,
              child: CustomPaint(
                painter: MosqueSilhouettePainter(
                  color: Color(0x18E6C868),
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
                child: Column(
                  children: [
                    // Top Bar: Hijri + Location | Dark Mode + Language + Bell
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => widget.onNavigateTab(3),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  prayer.hijriDateFormatted(isArabic: isAr),
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.warmOffWhite,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.location_on_outlined,
                                      size: 14,
                                      color: AppColors.goldLight,
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        prayer.cityName(isArabic: isAr),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.warmOffWhite
                                              .withValues(alpha: 0.9),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  prayer.gregorianDateFormatted(isArabic: isAr),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.whiteMuted
                                        .withValues(alpha: 0.65),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        DarkModeToggleButton(
                          isDark: isDark,
                          darkSurface: true,
                          tooltip: isAr ? 'الوضع الليلي' : 'Dark Mode',
                          onToggle: settings.toggleDarkMode,
                        ),
                        const SizedBox(width: 6),
                        LanguageTogglePill(
                          isArabic: isAr,
                          darkSurface: true,
                          onToggle: () =>
                              _toggleLanguage(settings, prayer, quran, athkar),
                        ),
                        const SizedBox(width: 6),
                        Material(
                          color: Colors.white.withValues(alpha: 0.12),
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => widget.onNavigateTab(3),
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.goldLight
                                      .withValues(alpha: 0.42),
                                ),
                              ),
                              child: const Icon(
                                Icons.notifications_none_rounded,
                                size: 17,
                                color: AppColors.warmOffWhite,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Embedded Glassmorphic Next Prayer Card
                    InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap: () => widget.onNavigateTab(3),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1A3222).withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: AppColors.sandWarmGold.withValues(alpha: 0.52),
                            width: 1.0,
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isAr
                                            ? 'صلاة ${next.name.label(isArabic: true)}'
                                            : '${next.name.label(isArabic: false)} Prayer',
                                        style: const TextStyle(
                                          fontFamily: 'Amiri',
                                          fontSize: 28,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.pureWhite,
                                          height: 1.15,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        remText,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.warmOffWhite
                                              .withValues(alpha: 0.90),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                AnimatedBuilder(
                                  animation: _breathController,
                                  builder: (context, _) {
                                    final scale =
                                        1.0 + _breathController.value * 0.04;
                                    return Transform.scale(
                                      scale: scale,
                                      child: SizedBox(
                                        width: 66,
                                        height: 66,
                                        child: CustomPaint(
                                          painter: _CircularProgressPainter(
                                            progress: progress,
                                            trackColor: Colors.white
                                                .withValues(alpha: 0.16),
                                            progressColor: AppColors.goldLight,
                                            strokeWidth: 4.5,
                                          ),
                                          child: Center(
                                            child: Icon(
                                              _prayerIcon(next.name),
                                              size: 24,
                                              color: AppColors.goldLight,
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            // Sleek gold progress bar with luminous knob
                            _GoldKnobProgressBar(progress: progress),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactPrayerBar(
    PrayerProvider prayer,
    PrayerName nextPrayerName,
    bool isAr,
    bool isDark,
  ) {
    final entries = prayer.schedule.entries;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? AppColors.nightCard : AppColors.softCardElevated,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.goldHairline, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.24)
                : AppColors.deepForestOlive.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: entries.map((entry) {
          final isNext = entry.name == nextPrayerName;
          final isPassed = entry.time.isBefore(prayer.now) && !isNext;
          final shortTime = _shortTime(entry.time, isAr: isAr);

          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => widget.onNavigateTab(3),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
                decoration: BoxDecoration(
                  color: isNext
                      ? (isDark
                          ? AppColors.deepForestOliveMid
                          : AppColors.softSand)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                  border: isNext
                      ? Border.all(
                          color: AppColors.sandWarmGold.withValues(alpha: 0.65),
                          width: 0.9,
                        )
                      : null,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _prayerIcon(entry.name),
                      size: 16,
                      color: isNext
                          ? (isDark
                              ? AppColors.goldLight
                              : AppColors.deepForestOlive)
                          : (isPassed
                              ? (isDark
                                  ? AppColors.nightMuted.withValues(alpha: 0.5)
                                  : AppColors.mutedOlive.withValues(alpha: 0.5))
                              : (isDark
                                  ? AppColors.sageLight
                                  : AppColors.calmSageGreen)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      entry.name.label(isArabic: isAr),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: isNext ? FontWeight.w800 : FontWeight.w600,
                        color: isNext
                            ? (isDark
                                ? AppColors.goldLight
                                : AppColors.deepForestOlive)
                            : (isPassed
                                ? (isDark
                                    ? AppColors.nightMuted
                                        .withValues(alpha: 0.65)
                                    : AppColors.mutedOlive
                                        .withValues(alpha: 0.65))
                                : (isDark
                                    ? AppColors.nightText
                                    : AppColors.darkCharcoal)),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      shortTime,
                      maxLines: 1,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: isNext
                            ? (isDark
                                ? AppColors.goldLight
                                : AppColors.deepForestOlive)
                            : (isDark
                                ? AppColors.nightMuted
                                : AppColors.mutedOlive),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  String _shortTime(DateTime dt, {required bool isAr}) {
    final h12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final h = h12.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return ArabicUtils.formatDigits('$h:$m', arabic: isAr);
  }

  Widget _buildOrnamentalDailyAyahCard(
    BuildContext context,
    QuranProvider quran,
    DailyAyahData? data,
    bool isAr,
    bool isDark,
  ) {
    final isPlaying = data != null &&
        quran.isSingleAyahPlaying(
          data.surah.number,
          data.ayah.numberInSurah,
        );
    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.nightCard : AppColors.softCardElevated,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.24)
                : AppColors.deepForestOlive.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: data == null
              ? null
              : () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => SurahReaderScreen(
                        surah: data.surah,
                        initialAyah: data.ayah.numberInSurah,
                      ),
                    ),
                  ),
          child: CustomPaint(
            painter: const OrnamentalAyahFramePainter(),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        size: 16,
                        color: AppColors.sandWarmGold,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isAr ? 'آية اليوم' : 'Ayah of the Day',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: titleColor,
                        ),
                      ),
                      const Spacer(),
                      if (data != null) ...[
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            quran.playSingleAyah(data.surah, data.ayah);
                          },
                          icon: Icon(
                            isPlaying
                                ? Icons.pause_circle_filled_rounded
                                : Icons.play_circle_outline_rounded,
                            size: 21,
                            color: titleColor,
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          onPressed: () {
                            SharePlus.instance.share(
                              ShareParams(
                                text:
                                    '﴿ ${data.ayah.text} ﴾\n— ${data.surah.cleanArabicName} (${data.ayah.numberInSurah})\nتطبيق سَكِينَة',
                              ),
                            );
                          },
                          icon: const Icon(
                            Icons.share_outlined,
                            size: 18,
                            color: AppColors.sandWarmGold,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (data == null)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: CircularProgressIndicator(
                        color: AppColors.sandWarmGold,
                        strokeWidth: 2,
                      ),
                    )
                  else ...[
                    Text(
                      '﴿ ${data.ayah.text} ﴾',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 22,
                        height: 1.95,
                        fontWeight: FontWeight.w700,
                        color:
                            isDark ? AppColors.nightText : AppColors.darkCharcoal,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      isAr
                          ? '${data.surah.cleanArabicName} • آية ${ArabicUtils.formatInt(data.ayah.numberInSurah)}'
                          : '${data.surah.englishName} • Ayah ${data.ayah.numberInSurah}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? AppColors.nightMuted
                            : AppColors.mutedOlive,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDailyWirdCard(
    BuildContext context,
    AthkarProvider athkar,
    bool isAr,
    bool isDark,
  ) {
    final activeCategoryId = athkar.activeWirdCategoryId;
    final progress = athkar.activeWirdProgress;
    final percent = athkar.activeWirdPercent;
    final subtitle = athkar.activeWirdTitle(isArabic: isAr);
    final textColor = isDark ? AppColors.nightText : AppColors.deepForestOlive;

    return SakinaCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      borderRadius: 20,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => AthkarCategoryScreen(
            category: AthkarRepository.categoryById(activeCategoryId),
          ),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 58,
            height: 58,
            child: CustomPaint(
              painter: _CircularProgressPainter(
                progress: progress,
                trackColor: isDark
                    ? Colors.white.withValues(alpha: 0.12)
                    : AppColors.softSand,
                progressColor: isDark
                    ? AppColors.goldLight
                    : AppColors.sandWarmGold,
                strokeWidth: 5.5,
              ),
              child: Center(
                child: Text(
                  isAr ? '${ArabicUtils.formatInt(percent)}٪' : '$percent%',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: textColor,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr
                      ? 'الورد اليومي: ${ArabicUtils.formatInt(percent)}٪'
                      : 'Daily Wird: $percent%',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isAr
                      ? '$subtitle • تسبيح اليوم: ${ArabicUtils.formatInt(athkar.tasbihTotalToday)}'
                      : '$subtitle • Today\'s Tasbih: ${athkar.tasbihTotalToday}',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? AppColors.nightMuted : AppColors.mutedOlive,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.sandWarmGold,
            size: 24,
          ),
        ],
      ),
    );
  }

  Widget _buildQuickShortcuts(
    BuildContext context,
    QuranProvider quran,
    bool isAr,
    bool isDark,
  ) {
    return Row(
      children: [
        Expanded(
          child: _ShortcutTile(
            icon: Icons.wb_twilight_rounded,
            label: isAr ? 'أذكار الصباح' : 'Morning',
            tint: isDark ? AppColors.nightChipSand : AppColors.pastelSand,
            isDark: isDark,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => AthkarCategoryScreen(
                  category: AthkarRepository.categoryById('morning'),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ShortcutTile(
            icon: Icons.touch_app_rounded,
            label: isAr ? 'المسبحة' : 'Tasbih',
            tint: isDark ? AppColors.nightChipSage : AppColors.pastelSage,
            isDark: isDark,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TasbihScreen()),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ShortcutTile(
            icon: Icons.menu_book_rounded,
            label: isAr ? 'متابعة القراءة' : 'Continue',
            tint: isDark ? AppColors.nightCardElevated : AppColors.softCardTint,
            isDark: isDark,
            onTap: () {
              final s = quran.surahByNumber(quran.lastReadSurah);
              if (s != null) {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => SurahReaderScreen(
                      surah: s,
                      initialAyah: quran.lastReadAyah,
                    ),
                  ),
                );
              } else {
                widget.onNavigateTab(1);
              }
            },
          ),
        ),
      ],
    );
  }
}

class _GoldKnobProgressBar extends StatelessWidget {
  final double progress;

  const _GoldKnobProgressBar({required this.progress});

  @override
  Widget build(BuildContext context) {
    final p = progress.clamp(0.04, 1.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final knobX = (w * p).clamp(7.0, w - 7.0);
        return SizedBox(
          height: 14,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                height: 5,
                width: w,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              Positioned.directional(
                textDirection: Directionality.of(context),
                start: 0,
                child: Container(
                  height: 5,
                  width: knobX,
                  decoration: BoxDecoration(
                    gradient: AppColors.goldGradient,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              Positioned.directional(
                textDirection: Directionality.of(context),
                start: knobX - 7,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.goldLight,
                    border: Border.all(
                      color: AppColors.deepForestOlive,
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.goldLight.withValues(alpha: 0.65),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ShortcutTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color tint;
  final bool isDark;
  final VoidCallback onTap;

  const _ShortcutTile({
    required this.icon,
    required this.label,
    required this.tint,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: tint,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.goldHairline, width: 0.7),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                color: isDark ? AppColors.goldLight : AppColors.deepForestOlive,
                size: 21,
              ),
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.nightText : AppColors.darkCharcoal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircularProgressPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color progressColor;
  final double strokeWidth;

  const _CircularProgressPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    final sweep = 2 * math.pi * progress.clamp(0.0, 1.0);
    if (sweep > 0.01) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..color = progressColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CircularProgressPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.progressColor != progressColor;
}
