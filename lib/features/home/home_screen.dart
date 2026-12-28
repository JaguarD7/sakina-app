import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../core/widgets/share_card_sheet.dart';
import '../../data/models/prayer_models.dart';
import '../../data/models/quran_models.dart';
import '../../data/models/spiritual_models.dart';
import '../../data/repositories/athkar_repository.dart';
import '../../data/repositories/hadith_repository.dart';
import '../../providers/athkar_provider.dart';
import '../../providers/prayer_provider.dart';
import '../../providers/quran_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/spiritual_provider.dart';
import '../../providers/update_provider.dart';
import '../athkar/athkar_category_screen.dart';
import '../athkar/tasbih_screen.dart';
import '../quran/surah_reader_screen.dart';
import '../spiritual/hadith_screen.dart';
import '../spiritual/khatmah_screen.dart';
import '../spiritual/names_of_allah_screen.dart';
import '../spiritual/occasions_nafilah_screen.dart';
import '../spiritual/offline_quran_audio_screen.dart';
import '../spiritual/prayer_tracker_screen.dart';
import '../spiritual/ruqyah_screen.dart';
import '../spiritual/zakat_calculator_screen.dart';

class HomeScreen extends StatefulWidget {
  final ValueChanged<int> onNavigateTab;

  const HomeScreen({super.key, required this.onNavigateTab});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late final AnimationController _breathController;
  late final AnimationController _ambientController;

  @override
  void initState() {
    super.initState();
    _breathController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _breathController.dispose();
    _ambientController.dispose();
    super.dispose();
  }

  String _timeGreeting(DateTime now, {required bool isAr}) {
    final h = now.hour;
    if (h >= 4 && h < 11) {
      return isAr ? 'صباح الخير والسكينة' : 'Blessed Morning of Peace';
    } else if (h >= 11 && h < 16) {
      return isAr ? 'طاب يومك بذكر الله' : 'May Your Day Be Filled with Dhikr';
    } else if (h >= 16 && h < 20) {
      return isAr ? 'مساء الطمأنينة والسكينة' : 'Serene Evening of Tranquility';
    } else {
      return isAr ? 'أمسينا وأمسى الملك لله' : 'Peaceful Night in Remembrance';
    }
  }

  IconData _greetingIcon(DateTime now) {
    final h = now.hour;
    if (h >= 4 && h < 11) return Icons.wb_twilight_rounded;
    if (h >= 11 && h < 16) return Icons.wb_sunny_rounded;
    if (h >= 16 && h < 20) return Icons.nights_stay_outlined;
    return Icons.auto_awesome_rounded;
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

  Widget _stagger(int index, Widget child) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 380 + index * 90),
      curve: Curves.easeOutCubic,
      builder: (context, value, widgetChild) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 16),
            child: widgetChild,
          ),
        );
      },
      child: child,
    );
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
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        children: [
          // 1. Animated Scenic Curved Hero with Ken-Burns Mosque Arches & Golden Motes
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (updater.showBanner && updater.latestRelease != null) ...[
                  _stagger(0, _buildUpdateBanner(updater, isAr, isDark)),
                  const SizedBox(height: 12),
                ],

                _buildSpecialDayBanner(context, settings, prayer, isAr, isDark),

                // 2. 6-Column Compact Prayer Times Bar with Sand-Gold Active Highlight
                _stagger(
                  1,
                  _buildCompactPrayerBar(prayer, next.name, isAr, isDark),
                ),
                const SizedBox(height: 18),

                // 3. Lively Visual Journey Carousel ("رحلتك الإيمانية اليوم")
                _stagger(
                  2,
                  _buildVisualJourneyCarousel(
                    context,
                    prayer,
                    quran,
                    athkar,
                    isAr,
                    isDark,
                  ),
                ),
                const SizedBox(height: 18),

                // 4. Ornamental Double-Line Corner-Bracket Framed "آية اليوم" Card
                _stagger(
                  3,
                  _buildOrnamentalDailyAyahCard(
                    context,
                    quran,
                    dailyAyah,
                    isAr,
                    isDark,
                  ),
                ),
                const SizedBox(height: 14),

                // 5. Clean "الورد اليومي" Progress Ring Card
                _stagger(
                  4,
                  _buildDailyWirdCard(context, athkar, isAr, isDark),
                ),
                const SizedBox(height: 18),

                // 6. Compact "أدوات سكينة" Quick Grid linking to all 7 new features
                _stagger(5, _buildSakinaToolsGrid(context, isAr, isDark)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecialDayBanner(
    BuildContext context,
    SettingsProvider settings,
    PrayerProvider prayer,
    bool isAr,
    bool isDark,
  ) {
    final now = prayer.now;
    final isRamadan = IslamicOccasionCalculator.isRamadan(
      now,
      hijriOffset: settings.hijriOffsetDays,
    );
    final isWhite = IslamicOccasionCalculator.isWhiteDay(
      now,
      hijriOffset: settings.hijriOffsetDays,
    );
    final isFriday = now.weekday == DateTime.friday;
    if (!isRamadan && !isWhite && !isFriday) return const SizedBox.shrink();

    final label = isRamadan
        ? (isAr ? 'رمضان مبارك — عرض السحور والإفطار' : 'Ramadan Mubarak — Suhoor & Iftar')
        : isFriday
            ? (isAr ? 'جمعة مباركة — لا تنسَ سورة الكهف' : 'Blessed Friday — Read Surah Al-Kahf')
            : (isAr ? 'اليوم من الأيام البيض المستحب صيامها' : 'Blessed White Day Fasting (13–15)');
    final icon = isRamadan
        ? Icons.nights_stay_rounded
        : (isFriday ? Icons.menu_book_rounded : Icons.brightness_3_rounded);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SakinaCard(
        color: isDark ? AppColors.nightChipSand : AppColors.pastelSand,
        borderRadius: 16,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const OccasionsNafilahScreen(),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.mutedChampagneGold, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: isDark ? AppColors.goldLight : AppColors.deepForestOlive,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.sandWarmGold,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSakinaToolsGrid(
    BuildContext context,
    bool isAr,
    bool isDark,
  ) {
    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final tools = <({IconData icon, String label, Widget screen})>[
      (
        icon: Icons.format_quote_rounded,
        label: isAr ? 'الأحاديث النبوية' : 'Hadiths',
        screen: const HadithScreen(),
      ),
      (
        icon: Icons.bookmark_added_outlined,
        label: isAr ? 'الختمة' : 'Khatmah',
        screen: const KhatmahScreen(),
      ),
      (
        icon: Icons.fact_check_outlined,
        label: isAr ? 'متتبع الصلاة' : 'Tracker',
        screen: const PrayerTrackerScreen(),
      ),
      (
        icon: Icons.nights_stay_outlined,
        label: isAr ? 'النوافل ورمضان' : 'Occasions',
        screen: const OccasionsNafilahScreen(),
      ),
      (
        icon: Icons.auto_awesome_rounded,
        label: isAr ? 'أسماء الله' : '99 Names',
        screen: const NamesOfAllahScreen(),
      ),
      (
        icon: Icons.shield_outlined,
        label: isAr ? 'الرقية الشرعية' : 'Ruqyah',
        screen: const RuqyahScreen(),
      ),
      (
        icon: Icons.calculate_outlined,
        label: isAr ? 'حاسبة الزكاة' : 'Zakat',
        screen: const ZakatCalculatorScreen(),
      ),
      (
        icon: Icons.download_for_offline_outlined,
        label: isAr ? 'تلاوات أوفلاين' : 'Offline Audio',
        screen: const OfflineQuranAudioScreen(),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            isAr ? 'أدوات سكينة' : 'Sakina Tools',
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: titleColor,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: tools.map((t) {
            return SizedBox(
              width: (MediaQuery.of(context).size.width - 32 - 16) / 3,
              child: SakinaCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                borderRadius: 16,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => t.screen),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(t.icon, color: titleColor, size: 22),
                    const SizedBox(height: 5),
                    Text(
                      t.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.2,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? AppColors.nightText
                            : AppColors.darkCharcoal,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildVisualJourneyCarousel(
    BuildContext context,
    PrayerProvider prayer,
    QuranProvider quran,
    AthkarProvider athkar,
    bool isAr,
    bool isDark,
  ) {
    final spiritual = context.watch<SpiritualProvider>();
    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final lastSurah = quran.surahByNumber(quran.lastReadSurah);
    final activeCategoryId = athkar.activeWirdCategoryId;
    final next = prayer.nextPrayer;
    final plan = spiritual.khatmahPlan;
    final todayLog = spiritual.todayLog;

    final cards = <Widget>[
      _VisualJourneyCard(
        imagePath: 'assets/images/card_misbaha.jpg',
        title: isAr ? 'التسبيح' : 'Tasbih',
        subtitle: isAr ? 'سبّح الله واذكره' : 'Remember & glorify Allah',
        badge: isAr
            ? '${ArabicUtils.formatInt(athkar.tasbihTotalToday)} تسبيحة'
            : '${athkar.tasbihTotalToday} today',
        icon: Icons.grain_rounded,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const TasbihScreen()),
        ),
      ),
      _VisualJourneyCard(
        imagePath: 'assets/images/card_quran_light.jpg',
        title: isAr ? 'خطّة الختمة' : 'Khatmah Plan',
        subtitle: isAr
            ? 'صفحة ${ArabicUtils.formatInt(plan.currentPage.clamp(1, 604))} من ٦٠٤'
            : 'Page ${plan.currentPage.clamp(1, 604)} of 604',
        badge: isAr
            ? '${ArabicUtils.formatInt(plan.progressPercent)}٪ مكتمل'
            : '${plan.progressPercent}% done',
        icon: Icons.bookmark_added_outlined,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const KhatmahScreen()),
        ),
      ),
      _VisualJourneyCard(
        imagePath: 'assets/images/card_morning_athkar.jpg',
        title: athkar.activeWirdTitle(isArabic: isAr),
        subtitle: isAr ? 'أذكار موثّقة وطمأنينة' : 'Verified daily Athkar',
        badge: isAr
            ? '${ArabicUtils.formatInt(athkar.activeWirdPercent)}٪ مكتمل'
            : '${athkar.activeWirdPercent}% done',
        icon: Icons.wb_twilight_rounded,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => AthkarCategoryScreen(
              category: AthkarRepository.categoryById(activeCategoryId),
            ),
          ),
        ),
      ),
      _VisualJourneyCard(
        imagePath: 'assets/images/hero_haram_dawn.jpg',
        title: isAr ? 'متتبع الصلوات' : 'Prayer Tracker',
        subtitle: isAr
            ? 'الفروض اليوم: ${ArabicUtils.formatInt(todayLog.obligatoryCount)}/٥'
            : 'Fard today: ${todayLog.obligatoryCount}/5',
        badge: isAr ? 'خاص بجهازك' : 'Private Log',
        icon: Icons.fact_check_outlined,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const PrayerTrackerScreen()),
        ),
      ),
      _VisualJourneyCard(
        imagePath: 'assets/images/card_quran_light.jpg',
        title: isAr ? 'متابعة القراءة' : 'Continue Reading',
        subtitle: lastSurah != null
            ? (isAr
                ? '${lastSurah.cleanArabicName} • آية ${ArabicUtils.formatInt(quran.lastReadAyah)}'
                : '${lastSurah.englishName} • Ayah ${quran.lastReadAyah}')
            : (isAr ? 'تصفّح المصحف الشريف' : 'Open the Holy Mushaf'),
        badge: isAr ? 'القرآن الكريم' : 'Quran',
        icon: Icons.menu_book_rounded,
        onTap: () {
          if (lastSurah != null) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => SurahReaderScreen(
                  surah: lastSurah,
                  initialAyah: quran.lastReadAyah,
                ),
              ),
            );
          } else {
            widget.onNavigateTab(1);
          }
        },
      ),
      _VisualJourneyCard(
        imagePath: 'assets/images/hero_haram_dawn.jpg',
        title: isAr ? 'حديث اليوم' : 'Hadith of the Day',
        subtitle: HadithRepository.dailyHadith(prayer.now).titleAr,
        badge: isAr ? 'صحيح وموثّق' : 'Authentic',
        icon: Icons.format_quote_rounded,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const HadithScreen()),
        ),
      ),
      _VisualJourneyCard(
        imagePath: 'assets/images/hero_haram_dawn.jpg',
        title: isAr ? 'مواقيت الصلاة' : 'Prayer Times',
        subtitle: isAr
            ? 'القادمة: ${next.name.label(isArabic: true)} • ${ArabicUtils.formatTime(next.time, isArabic: true)}'
            : 'Next: ${next.name.label(isArabic: false)} • ${ArabicUtils.formatTime(next.time, isArabic: false)}',
        badge: isAr ? 'تقويم أم القرى' : 'Umm Al-Qura',
        icon: Icons.schedule_rounded,
        onTap: () => widget.onNavigateTab(3),
      ),
      _VisualJourneyCard(
        imagePath: 'assets/images/card_morning_athkar.jpg',
        title: isAr ? 'اتجاه القبلة' : 'Qibla',
        subtitle: isAr
            ? 'دقة WGS-84 • ${ArabicUtils.formatDigits(prayer.qiblaBearing.toStringAsFixed(1), arabic: true)}°'
            : 'WGS-84 • ${prayer.qiblaBearing.toStringAsFixed(1)}°',
        badge: isAr ? 'تحديد تلقائي' : 'Auto GPS',
        icon: Icons.explore_rounded,
        onTap: () => widget.onNavigateTab(4),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                size: 16,
                color: AppColors.sandWarmGold,
              ),
              const SizedBox(width: 6),
              Text(
                isAr ? 'رحلتك الإيمانية اليوم' : 'Your Spiritual Journey',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: titleColor,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 148,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            clipBehavior: Clip.none,
            itemCount: cards.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, i) => cards[i],
          ),
        ),
      ],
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
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Color(0x36122419),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
        child: Stack(
          children: [
            // Scenic Ken-Burns animated Mosque Arches photograph
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _ambientController,
                builder: (context, child) {
                  final scale = 1.0 + _ambientController.value * 0.075;
                  final dx = (_ambientController.value - 0.5) * 10;
                  return Transform.translate(
                    offset: Offset(dx, 0),
                    child: Transform.scale(scale: scale, child: child),
                  );
                },
                child: Image.asset(
                  'assets/images/hero_haram_dawn.jpg',
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
            // Refined emerald-to-dark-gold readability scrim
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFF102016).withValues(alpha: 0.72),
                      const Color(0xFF162C1E).withValues(alpha: 0.62),
                      const Color(0xFF0E1D14).withValues(alpha: 0.88),
                    ],
                  ),
                ),
              ),
            ),
            // Subtle drifting golden light motes
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _ambientController,
                  builder: (context, _) => CustomPaint(
                    painter: _AmbientLightMotesPainter(
                      progress: _ambientController.value,
                    ),
                  ),
                ),
              ),
            ),
            // Subtle arabesque pattern overlay
            const Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: ArabesquePatternPainter(
                    color: Color(0x0CD4AF37),
                    cellSize: 64,
                  ),
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
                child: Column(
                  children: [
                    // Top Bar: Greeting + Hijri + Location | Dark Mode + Language + Bell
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
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.goldLight
                                        .withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: AppColors.goldLight
                                          .withValues(alpha: 0.42),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        _greetingIcon(prayer.now),
                                        size: 12.5,
                                        color: AppColors.goldLight,
                                      ),
                                      const SizedBox(width: 5),
                                      Flexible(
                                        child: Text(
                                          _timeGreeting(prayer.now, isAr: isAr),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.goldLight,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  prayer.hijriDateFormatted(isArabic: isAr),
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.pureWhite,
                                    shadows: [
                                      Shadow(
                                        color: Color(0x66000000),
                                        blurRadius: 8,
                                      ),
                                    ],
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
                                        '${prayer.cityName(isArabic: isAr)} • ${prayer.gregorianDateFormatted(isArabic: isAr)}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.warmOffWhite
                                              .withValues(alpha: 0.9),
                                        ),
                                      ),
                                    ),
                                  ],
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
                          color: Colors.white.withValues(alpha: 0.14),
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
                                      .withValues(alpha: 0.48),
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
                          color: const Color(0xFF14281C).withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: AppColors.goldLight.withValues(alpha: 0.45),
                            width: 1.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.24),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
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
                                          fontSize: 29,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.pureWhite,
                                          height: 1.15,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        ArabicUtils.formatTime(
                                          next.time,
                                          isArabic: isAr,
                                        ),
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.goldLight
                                              .withValues(alpha: 0.95),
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
                                        1.0 + _breathController.value * 0.045;
                                    return Transform.scale(
                                      scale: scale,
                                      child: SizedBox(
                                        width: 62,
                                        height: 62,
                                        child: CustomPaint(
                                          painter: _CircularProgressPainter(
                                            progress: progress,
                                            trackColor: Colors.white
                                                .withValues(alpha: 0.18),
                                            progressColor: AppColors.goldLight,
                                            strokeWidth: 4.5,
                                          ),
                                          child: Center(
                                            child: Icon(
                                              _prayerIcon(next.name),
                                              size: 22,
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
                            const SizedBox(height: 12),
                            // Live Hours : Minutes : Seconds countdown
                            Builder(
                              builder: (context) {
                                final totalSec = remaining.inSeconds.clamp(0, 86400 * 2);
                                final hh = (totalSec ~/ 3600).toString().padLeft(2, '0');
                                final mm = ((totalSec % 3600) ~/ 60).toString().padLeft(2, '0');
                                final ss = (totalSec % 60).toString().padLeft(2, '0');
                                Widget box(String val, String label) {
                                  return Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                        horizontal: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(alpha: 0.24),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: AppColors.goldLight
                                              .withValues(alpha: 0.35),
                                        ),
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            ArabicUtils.formatDigits(
                                              val,
                                              arabic: isAr,
                                            ),
                                            style: const TextStyle(
                                              fontSize: 22,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.goldLight,
                                              height: 1.05,
                                              fontFeatures: [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            label,
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.warmOffWhite
                                                  .withValues(alpha: 0.78),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }

                                return Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: Row(
                                    children: [
                                      box(hh, isAr ? 'ساعة' : 'HRS'),
                                      const Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 5,
                                        ),
                                        child: Text(
                                          ':',
                                          style: TextStyle(
                                            color: AppColors.goldLight,
                                            fontSize: 20,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      box(mm, isAr ? 'دقيقة' : 'MIN'),
                                      const Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 5,
                                        ),
                                        child: Text(
                                          ':',
                                          style: TextStyle(
                                            color: AppColors.goldLight,
                                            fontSize: 20,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      box(ss, isAr ? 'ثانية' : 'SEC'),
                                    ],
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 12),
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
                          constraints:
                              const BoxConstraints(minWidth: 32, minHeight: 32),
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
                          constraints:
                              const BoxConstraints(minWidth: 32, minHeight: 32),
                          onPressed: () {
                            ShareCardSheet.show(
                              context,
                              badge: isAr ? 'آية اليوم' : 'Ayah of the Day',
                              text: '﴿ ${data.ayah.text} ﴾',
                              subtitle: isAr
                                  ? '${data.surah.cleanArabicName} • آية ${ArabicUtils.formatInt(data.ayah.numberInSurah)}'
                                  : '${data.surah.englishName} • Ayah ${data.ayah.numberInSurah}',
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
                        color: isDark
                            ? AppColors.nightText
                            : AppColors.darkCharcoal,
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
}

class _VisualJourneyCard extends StatefulWidget {
  final String imagePath;
  final String title;
  final String subtitle;
  final String badge;
  final IconData icon;
  final VoidCallback onTap;

  const _VisualJourneyCard({
    required this.imagePath,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.icon,
    required this.onTap,
  });

  @override
  State<_VisualJourneyCard> createState() => _VisualJourneyCardState();
}

class _VisualJourneyCardState extends State<_VisualJourneyCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: Container(
          width: 196,
          height: 148,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppColors.goldLight.withValues(alpha: 0.42),
              width: 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.22),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(19),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  widget.imagePath,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    decoration:
                        const BoxDecoration(gradient: AppColors.heroGradient),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.14),
                        const Color(0xFF0E1D14).withValues(alpha: 0.56),
                        const Color(0xFF0A160F).withValues(alpha: 0.92),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3.5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.42),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppColors.goldLight.withValues(alpha: 0.45),
                            width: 0.8,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              widget.icon,
                              size: 12,
                              color: AppColors.goldLight,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                widget.badge,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.goldLight,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Text(
                        widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.pureWhite,
                          shadows: [
                            Shadow(color: Color(0x80000000), blurRadius: 6),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.2,
                          color: AppColors.warmOffWhite.withValues(alpha: 0.86),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AmbientLightMotesPainter extends CustomPainter {
  final double progress;

  const _AmbientLightMotesPainter({required this.progress});

  static const List<({double x, double y, double r, double speed, double phase})>
      _motes = [
    (x: 0.12, y: 0.25, r: 2.0, speed: 1.0, phase: 0.1),
    (x: 0.28, y: 0.65, r: 1.5, speed: 0.8, phase: 1.4),
    (x: 0.46, y: 0.18, r: 2.4, speed: 1.1, phase: 2.3),
    (x: 0.62, y: 0.72, r: 1.8, speed: 0.9, phase: 3.1),
    (x: 0.78, y: 0.35, r: 2.2, speed: 1.2, phase: 4.0),
    (x: 0.88, y: 0.55, r: 1.4, speed: 0.7, phase: 5.2),
    (x: 0.35, y: 0.48, r: 1.3, speed: 1.0, phase: 2.0),
    (x: 0.70, y: 0.15, r: 1.7, speed: 0.85, phase: 0.8),
    (x: 0.18, y: 0.82, r: 2.1, speed: 0.95, phase: 3.9),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress * 2 * math.pi;
    for (final m in _motes) {
      final dy = math.sin(t * m.speed + m.phase) * 14.0;
      final dx = math.cos(t * 0.6 + m.phase) * 8.0;
      final alpha = 0.22 + 0.35 * (0.5 + 0.5 * math.sin(t * 1.3 + m.phase));
      final pos = Offset(m.x * size.width + dx, m.y * size.height + dy);
      canvas.drawCircle(
        pos,
        m.r * 2.4,
        Paint()
          ..color = AppColors.goldLight.withValues(alpha: alpha * 0.28)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawCircle(
        pos,
        m.r,
        Paint()..color = AppColors.goldLight.withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AmbientLightMotesPainter oldDelegate) =>
      oldDelegate.progress != progress;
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
