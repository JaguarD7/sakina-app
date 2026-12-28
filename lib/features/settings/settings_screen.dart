import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../data/models/prayer_models.dart';
import '../../data/models/quran_models.dart';
import '../../providers/adhan_audio_provider.dart';
import '../../providers/athkar_provider.dart';
import '../../providers/mosque_provider.dart';
import '../../providers/prayer_provider.dart';
import '../../providers/quran_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/update_provider.dart';
import '../../services/notification_service.dart';
import '../mosque/mosque_silent_screen.dart';
import '../prayer/muezzin_picker_screen.dart';
import '../prayer/prayer_qibla_screen.dart';
import '../quran/qari_picker_screen.dart';
import '../spiritual/hadith_screen.dart';
import '../spiritual/khatmah_screen.dart';
import '../spiritual/khushu_session_screen.dart';
import '../spiritual/mood_sakina_screen.dart';
import '../spiritual/names_of_allah_screen.dart';
import '../spiritual/occasions_nafilah_screen.dart';
import '../spiritual/offline_quran_audio_screen.dart';
import '../spiritual/prayer_tracker_screen.dart';
import '../spiritual/ruqyah_screen.dart';
import '../spiritual/womens_companion_screen.dart';
import '../spiritual/zakat_calculator_screen.dart';
import 'app_settings_screen.dart';

/// Clean More hub screen. Detailed preferences live in [AppSettingsScreen].
/// Language and Dark Mode toggles live strictly in the top header bar.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final prayer = context.watch<PrayerProvider>();
    final quran = context.watch<QuranProvider>();
    final athkar = context.watch<AthkarProvider>();
    final updater = context.watch<UpdateProvider>();
    final palette = context.palette;
    final isAr = settings.isArabic;
    final isDark = settings.isDarkMode;

    final exclusives = <({
      IconData icon,
      String ar,
      String en,
      String subAr,
      String subEn,
      Color tint,
      Widget screen,
    })>[
      (
        icon: Icons.favorite_outline_rounded,
        ar: 'سكينة القلب',
        en: 'Heart Serenity',
        subAr: 'آيات وأدعية حسب شعورك',
        subEn: 'Verses by your mood',
        tint: const Color(0xFF3E7A65),
        screen: const MoodSakinaScreen(),
      ),
      (
        icon: Icons.spa_outlined,
        ar: 'رفيقة المسلمة',
        en: 'Muslimah Space',
        subAr: 'خصوصية ١٠٠٪ وقضاء وأذكار',
        subEn: 'Private Qada & checklist',
        tint: const Color(0xFF8E3B5A),
        screen: const WomensCompanionScreen(),
      ),
      (
        icon: Icons.self_improvement_rounded,
        ar: 'جلسة خشوع',
        en: 'Khushu Session',
        subAr: 'تنفّس هادئ مع ذكر الله',
        subEn: 'Guided breathing & dhikr',
        tint: const Color(0xFF4B3675),
        screen: const KhushuSessionScreen(),
      ),
      (
        icon: Icons.palette_outlined,
        ar: 'ثيمات سكينة',
        en: 'Sakina Themes',
        subAr: 'زمردي • وردي • لافندر • أندلسي',
        subEn: '4 luxury light/dark themes',
        tint: const Color(0xFF1B3B5E),
        screen: const AppSettingsScreen(focusThemes: true),
      ),
    ];

    final tools = <({IconData icon, String ar, String en, Widget screen})>[
      (
        icon: Icons.format_quote_rounded,
        ar: 'الأحاديث النبوية',
        en: 'Hadiths',
        screen: const HadithScreen(),
      ),
      (
        icon: Icons.bookmark_added_outlined,
        ar: 'خطة الختمة',
        en: 'Khatmah Plan',
        screen: const KhatmahScreen(),
      ),
      (
        icon: Icons.fact_check_outlined,
        ar: 'متتبع الصلاة',
        en: 'Prayer Tracker',
        screen: const PrayerTrackerScreen(),
      ),
      (
        icon: Icons.nights_stay_outlined,
        ar: 'النوافل ورمضان',
        en: 'Nafilah & Ramadan',
        screen: const OccasionsNafilahScreen(),
      ),
      (
        icon: Icons.auto_awesome_rounded,
        ar: 'أسماء الله الحسنى',
        en: '99 Names',
        screen: const NamesOfAllahScreen(),
      ),
      (
        icon: Icons.shield_outlined,
        ar: 'الرقية الشرعية',
        en: 'Ruqyah',
        screen: const RuqyahScreen(),
      ),
      (
        icon: Icons.calculate_outlined,
        ar: 'حاسبة الزكاة',
        en: 'Zakat Calculator',
        screen: const ZakatCalculatorScreen(),
      ),
      (
        icon: Icons.download_for_offline_outlined,
        ar: 'تلاوات بدون نت',
        en: 'Offline Audio',
        screen: const OfflineQuranAudioScreen(),
      ),
    ];

    return SafeArea(
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 32),
        children: [
          // Top Header (Dark Mode & Language toggles live here exclusively)
          Row(
            children: [
              Expanded(
                child: Text(
                  isAr ? 'المزيد' : 'More',
                  style: TextStyle(
                    fontFamily: isAr ? 'Amiri' : 'Inter',
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: palette.primary,
                  ),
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
                  final next = isAr ? 'en' : 'ar';
                  final nextIsAr = next == 'ar';
                  await settings.setLanguage(next);
                  if (!context.mounted) return;
                  final notifier = context.read<NotificationService>();
                  await Future.wait([
                    prayer.syncWidgetNow(),
                    quran.syncDailyAyahWidget(),
                    athkar.syncWidgetNow(),
                    notifier.scheduleHourlyAthkar(
                      enabled: settings.hourlyAthkarEnabled,
                      intervalHours: settings.athkarIntervalHours,
                      isArabic: nextIsAr,
                    ),
                    notifier.scheduleHourlyHadiths(
                      enabled: settings.hourlyHadithEnabled,
                      intervalHours: settings.hadithIntervalHours,
                      isArabic: nextIsAr,
                    ),
                  ]);
                },
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Featured App Settings & Themes Banner
          SakinaCard(
            showArabesque: true,
            gradient: palette.heroGradient,
            padding: const EdgeInsets.all(16),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const AppSettingsScreen(),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: palette.accentLight.withValues(alpha: 0.45),
                      width: 0.9,
                    ),
                  ),
                  child: Icon(
                    Icons.tune_rounded,
                    color: palette.accentLight,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isAr
                            ? 'إعدادات التطبيق والثيمات'
                            : 'App Settings & Themes',
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        isAr
                            ? 'الثيم الحالي: ${settings.themeStyle.shortLabel(isArabic: true)} • إشعارات، خط المصحف، الويدجات'
                            : 'Active: ${settings.themeStyle.shortLabel(isArabic: false)} • Alerts, font & widgets',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (final st in AppThemeStyle.values)
                            Container(
                              width: 18,
                              height: 18,
                              margin: const EdgeInsetsDirectional.only(end: 6),
                              decoration: BoxDecoration(
                                color: st.previewAccent,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: settings.themeStyle == st
                                      ? Colors.white
                                      : Colors.white.withValues(alpha: 0.25),
                                  width: settings.themeStyle == st ? 2.2 : 0.8,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: palette.accentLight,
                  size: 24,
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // ── Section 1: Exclusive Sakina Features (2x2 grid) ──
          _HubSectionHeader(
            isAr ? 'مزايا سكينة الحصرية' : 'Exclusive Sakina Features',
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.56,
            ),
            itemCount: exclusives.length,
            itemBuilder: (_, i) {
              final item = exclusives[i];
              return SakinaCard(
                borderRadius: 18,
                padding: const EdgeInsets.all(12),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => item.screen),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: item.tint.withValues(
                          alpha: palette.isDark ? 0.34 : 0.14,
                        ),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        item.icon,
                        color: palette.isDark ? palette.accentLight : item.tint,
                        size: 20,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      isAr ? item.ar : item.en,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.2,
                        fontWeight: FontWeight.w800,
                        color: palette.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isAr ? item.subAr : item.subEn,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: palette.muted,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 20),

          // ── Section 2: Prayer Times, Voices & Mosque Auto-Silent ──
          _HubSectionHeader(
            isAr
                ? 'المواقيت والأصوات وحارس المسجد'
                : 'Prayers, Voices & Mosque Guard',
          ),
          const SizedBox(height: 8),
          Consumer<AdhanAudioProvider>(
            builder: (context, adhan, _) {
              final activeMuezzin = settings.muezzin;
              final activeFajr = settings.fajrMuezzin;
              final activeQari = settings.qari;
              final isMuezzinPlaying = adhan.isMuezzinActive(activeMuezzin.id);
              final isQariPreviewing =
                  quran.isQariPreviewActive(activeQari.id);

              return SakinaCard(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    ListTile(
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: palette.softTint,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.schedule_rounded,
                          color: palette.primary,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        isAr
                            ? 'مواقيت الصلاة وتنبيهات الأذان'
                            : 'Prayer Times & Alerts',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: palette.text,
                        ),
                      ),
                      subtitle: Text(
                        isAr
                            ? '${prayer.cityName(isArabic: true)} • القادمة: ${prayer.nextPrayer.name.label(isArabic: true)}'
                            : '${prayer.cityName(isArabic: false)} • Next: ${prayer.nextPrayer.name.label(isArabic: false)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11.5, color: palette.muted),
                      ),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: palette.muted,
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const PrayerQiblaScreen(),
                        ),
                      ),
                    ),
                    const Divider(indent: 16, endIndent: 16),
                    ListTile(
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: palette.softTint,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.mosque_rounded,
                          color: palette.primary,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        isAr
                            ? 'المؤذّن (${ArabicUtils.formatInt(MuezzinVoice.available.length)} صوت)'
                            : 'Muezzin (${MuezzinVoice.available.length} voices)',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: palette.text,
                        ),
                      ),
                      subtitle: Text(
                        settings.useDedicatedFajrAdhan
                            ? (isAr
                                ? '${activeMuezzin.nameAr} • الفجر: ${activeFajr.nameAr}'
                                : '${activeMuezzin.nameEn} • Fajr: ${activeFajr.nameEn}')
                            : activeMuezzin.label(isArabic: isAr),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11.5, color: palette.muted),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton.filledTonal(
                            style: IconButton.styleFrom(
                              backgroundColor: isMuezzinPlaying
                                  ? palette.accent
                                  : palette.softTint,
                              minimumSize: const Size(36, 36),
                            ),
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              adhan.togglePreview(activeMuezzin);
                            },
                            icon: Icon(
                              isMuezzinPlaying
                                  ? Icons.stop_rounded
                                  : Icons.play_arrow_rounded,
                              color: isMuezzinPlaying
                                  ? palette.primaryDark
                                  : palette.primary,
                              size: 19,
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: palette.muted,
                          ),
                        ],
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const MuezzinPickerScreen(),
                        ),
                      ),
                    ),
                    const Divider(indent: 16, endIndent: 16),
                    ListTile(
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: palette.softTint,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.record_voice_over_rounded,
                          color: palette.primary,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        isAr
                            ? 'قارئ القرآن (${ArabicUtils.formatInt(QariVoice.available.length)} قارئ)'
                            : 'Quran Reciter (${QariVoice.available.length} reciters)',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: palette.text,
                        ),
                      ),
                      subtitle: Text(
                        isAr ? activeQari.nameAr : activeQari.nameEn,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11.5, color: palette.muted),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton.filledTonal(
                            style: IconButton.styleFrom(
                              backgroundColor: isQariPreviewing
                                  ? palette.accent
                                  : palette.softTint,
                              minimumSize: const Size(36, 36),
                            ),
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              quran.toggleQariPreview(activeQari);
                            },
                            icon: Icon(
                              isQariPreviewing
                                  ? Icons.stop_rounded
                                  : Icons.play_arrow_rounded,
                              color: isQariPreviewing
                                  ? palette.primaryDark
                                  : palette.primary,
                              size: 19,
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: palette.muted,
                          ),
                        ],
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const QariPickerScreen(),
                        ),
                      ),
                    ),
                    const Divider(indent: 16, endIndent: 16),
                    Consumer<MosqueProvider>(
                      builder: (context, mosque, _) => ListTile(
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: palette.softTint,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            mosque.isSilencedBySakina
                                ? Icons.notifications_off_rounded
                                : Icons.mosque_outlined,
                            color: palette.primary,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          isAr
                              ? 'الوضع الصامت التلقائي في المسجد'
                              : 'Auto-Silent in Mosque',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: palette.text,
                          ),
                        ),
                        subtitle: Text(
                          !mosque.isSupportedPlatform
                              ? (isAr ? 'متاح على Android و iPhone' : 'Available on Android & iPhone')
                              : mosque.enabled
                                  ? (isAr
                                      ? 'مفعّل • نطاق ${ArabicUtils.formatInt(mosque.radiusMeters)} م'
                                      : 'Enabled • ${mosque.radiusMeters} m radius')
                                  : (isAr
                                      ? (mosque.isIos
                                          ? 'تنبيه تلقائي بالصامت عند دخول المسجد'
                                          : 'كتم الجوال تلقائياً عند دخول المسجد')
                                      : (mosque.isIos
                                          ? 'Auto mosque-entry silent alert'
                                          : 'Silence phone automatically on entry')),
                          style: TextStyle(
                            fontSize: 11.5,
                            color: palette.muted,
                          ),
                        ),
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          color: palette.muted,
                        ),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const MosqueSilentScreen(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 20),

          // ── Section 3: Library & Tools (8-tool 2-column grid) ──
          _HubSectionHeader(
            isAr ? 'مكتبة وعبادات سكينة' : 'Sakina Library & Worship',
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 2.6,
            ),
            itemCount: tools.length,
            itemBuilder: (_, i) {
              final item = tools[i];
              return SakinaCard(
                borderRadius: 16,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => item.screen),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: palette.softTint,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(item.icon, color: palette.primary, size: 19),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        isAr ? item.ar : item.en,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.2,
                          fontWeight: FontWeight.w800,
                          color: palette.text,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 24),

          // Compact Verified Sources & Attribution Footer
          Center(
            child: Column(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(13),
                    boxShadow: [
                      BoxShadow(
                        color: palette.isDark
                            ? Colors.black.withValues(alpha: 0.32)
                            : palette.primary.withValues(alpha: 0.14),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Image.asset(
                    'assets/images/sakina_logo.png',
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  '${AppStrings.appNameAr} • ${AppStrings.appNameEn} • v${updater.currentVersionName}',
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: palette.primary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  AppStrings.taglineAr,
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 13.5,
                    color: palette.accent,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  isAr
                      ? 'المصادر المعتمدة: مجمع الملك فهد لطباعة المصحف الشريف • تقويم أم القرى الرسمي • حصن المسلم • صحيح البخاري ومسلم'
                      : 'Sources: King Fahd Glorious Quran Complex • Umm Al-Qura • Hisn al-Muslim • Bukhari & Muslim',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10.5, color: palette.muted),
                ),
                const SizedBox(height: 8),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text.rich(
                    TextSpan(
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        letterSpacing: 0.6,
                        color: palette.muted,
                      ),
                      children: [
                        const TextSpan(text: 'Developed by '),
                        TextSpan(
                          text: 'A j',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                            color: palette.accent,
                          ),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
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

class _HubSectionHeader extends StatelessWidget {
  final String text;
  const _HubSectionHeader(this.text);

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Text(
      text,
      style: TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w800,
        color: palette.primary,
      ),
    );
  }
}
