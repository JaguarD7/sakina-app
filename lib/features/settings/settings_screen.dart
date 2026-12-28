import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../data/models/prayer_models.dart';
import '../../data/models/quran_models.dart';
import '../../data/models/spiritual_models.dart';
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
import '../quran/qari_picker_screen.dart';
import '../spiritual/hadith_screen.dart';
import '../spiritual/khatmah_screen.dart';
import '../spiritual/names_of_allah_screen.dart';
import '../spiritual/occasions_nafilah_screen.dart';
import '../spiritual/offline_quran_audio_screen.dart';
import '../spiritual/prayer_tracker_screen.dart';
import '../spiritual/ruqyah_screen.dart';
import '../spiritual/zakat_calculator_screen.dart';

/// Cleanly organized More & Settings screen with 5 scannable sections.
/// Language and Dark Mode controls live strictly in the top header bar.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  String _intervalLabel(int hours, bool isAr) {
    if (!isAr) return 'Every ${hours}h';
    switch (hours) {
      case 1:
        return 'كل ساعة';
      case 2:
        return 'كل ساعتين';
      case 3:
        return 'كل ٣ ساعات';
      default:
        return 'كل ٤ ساعات';
    }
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
    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final textColor = isDark ? AppColors.nightText : AppColors.deepForestOlive;
    final mutedColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;
    final fieldFill = isDark ? AppColors.nightSurface : AppColors.warmOffWhite;

    final tools = <({IconData icon, String ar, String en, Widget screen})>[
      (icon: Icons.format_quote_rounded, ar: 'الأحاديث النبوية', en: 'Hadiths', screen: const HadithScreen()),
      (icon: Icons.bookmark_added_outlined, ar: 'خطة الختمة', en: 'Khatmah Plan', screen: const KhatmahScreen()),
      (icon: Icons.fact_check_outlined, ar: 'متتبع الصلاة', en: 'Prayer Tracker', screen: const PrayerTrackerScreen()),
      (icon: Icons.nights_stay_outlined, ar: 'النوافل ورمضان', en: 'Nafilah & Ramadan', screen: const OccasionsNafilahScreen()),
      (icon: Icons.auto_awesome_rounded, ar: 'أسماء الله الحسنى', en: '99 Names', screen: const NamesOfAllahScreen()),
      (icon: Icons.shield_outlined, ar: 'الرقية الشرعية', en: 'Ruqyah', screen: const RuqyahScreen()),
      (icon: Icons.calculate_outlined, ar: 'حاسبة الزكاة', en: 'Zakat Calculator', screen: const ZakatCalculatorScreen()),
      (icon: Icons.download_for_offline_outlined, ar: 'تلاوات بدون نت', en: 'Offline Audio', screen: const OfflineQuranAudioScreen()),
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
                    fontFamily: 'Amiri',
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: titleColor,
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

          // ── Section 1: Library & Tools (2-column grid) ──
          _SettingsHeader(isAr ? 'مكتبة وأدوات سكينة' : 'Sakina Library & Tools'),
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
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => item.screen),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.softGoldTint,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(item.icon, color: titleColor, size: 19),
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
                          color: textColor,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 20),

          // ── Section 2: Audio Voices & Mosque Auto-Silent ──
          _SettingsHeader(
            isAr ? 'الأصوات وحارس المسجد' : 'Voices & Mosque Guard',
          ),
          const SizedBox(height: 8),
          Consumer<AdhanAudioProvider>(
            builder: (context, adhan, _) {
              final activeMuezzin = settings.muezzin;
              final activeFajr = settings.fajrMuezzin;
              final activeQari = settings.qari;
              final isMuezzinPlaying = adhan.isMuezzinActive(activeMuezzin.id);
              final isQariPreviewing =
                  quran.isSurahPlaying(1) && settings.qari.id == activeQari.id;

              return SakinaCard(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    ListTile(
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.softGoldTint,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.mosque_rounded, color: titleColor, size: 20),
                      ),
                      title: Text(
                        isAr
                            ? 'المؤذّن (${ArabicUtils.formatInt(MuezzinVoice.available.length)} صوت)'
                            : 'Muezzin (${MuezzinVoice.available.length} voices)',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textColor),
                      ),
                      subtitle: Text(
                        settings.useDedicatedFajrAdhan
                            ? (isAr
                                ? '${activeMuezzin.nameAr} • الفجر: ${activeFajr.nameAr}'
                                : '${activeMuezzin.nameEn} • Fajr: ${activeFajr.nameEn}')
                            : activeMuezzin.label(isArabic: isAr),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11.5, color: mutedColor),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton.filledTonal(
                            style: IconButton.styleFrom(
                              backgroundColor: isMuezzinPlaying
                                  ? AppColors.mutedChampagneGold
                                  : AppColors.softGoldTint,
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
                                  ? AppColors.deepForestOliveDark
                                  : titleColor,
                              size: 19,
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded, color: mutedColor),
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
                          color: AppColors.softGoldTint,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.record_voice_over_rounded, color: titleColor, size: 20),
                      ),
                      title: Text(
                        isAr
                            ? 'قارئ القرآن (${ArabicUtils.formatInt(QariVoice.available.length)} قارئ)'
                            : 'Quran Reciter (${QariVoice.available.length} reciters)',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textColor),
                      ),
                      subtitle: Text(
                        isAr ? activeQari.nameAr : activeQari.nameEn,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11.5, color: mutedColor),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton.filledTonal(
                            style: IconButton.styleFrom(
                              backgroundColor: isQariPreviewing
                                  ? AppColors.mutedChampagneGold
                                  : AppColors.softGoldTint,
                              minimumSize: const Size(36, 36),
                            ),
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              final fatiha = quran.surahByNumber(1);
                              if (fatiha != null) {
                                quran.playSurah(fatiha, autoAdvanceNextSurah: false);
                              }
                            },
                            icon: Icon(
                              isQariPreviewing
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              color: isQariPreviewing
                                  ? AppColors.deepForestOliveDark
                                  : titleColor,
                              size: 19,
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded, color: mutedColor),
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
                            color: AppColors.softGoldTint,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            mosque.isSilencedBySakina
                                ? Icons.notifications_off_rounded
                                : Icons.mosque_outlined,
                            color: titleColor,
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
                            color: textColor,
                          ),
                        ),
                        subtitle: Text(
                          !mosque.isSupportedPlatform
                              ? (isAr ? 'متاح على Android فقط' : 'Android only')
                              : mosque.enabled
                                  ? (isAr
                                      ? 'مفعّل • نطاق ${ArabicUtils.formatInt(mosque.radiusMeters)} م'
                                      : 'Enabled • ${mosque.radiusMeters} m radius')
                                  : (isAr
                                      ? 'كتم الجوال تلقائياً عند دخول المسجد'
                                      : 'Silence phone automatically on entry'),
                          style: TextStyle(fontSize: 11.5, color: mutedColor),
                        ),
                        trailing: Icon(Icons.chevron_right_rounded, color: mutedColor),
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

          // ── Section 3: Automatic Notifications & Reminders ──
          _SettingsHeader(
            isAr ? 'الإشعارات والتذكيرات التلقائية' : 'Automatic Notifications',
          ),
          const SizedBox(height: 8),
          SakinaCard(
            padding: const EdgeInsets.all(6),
            child: Column(
              children: [
                // Hourly Athkar
                SwitchListTile(
                  title: Text(
                    isAr ? 'تذكير الأذكار التلقائي' : 'Auto Athkar Reminders',
                    style: TextStyle(fontWeight: FontWeight.w700, color: textColor),
                  ),
                  subtitle: Text(
                    isAr
                        ? 'إشعار دوري بذكر الله (رأس كل ساعة)'
                        : 'Periodic Dhikr alerts (on the hour)',
                    style: TextStyle(fontSize: 12, color: mutedColor),
                  ),
                  activeThumbColor: AppColors.goldLight,
                  value: settings.hourlyAthkarEnabled,
                  onChanged: (val) async {
                    await settings.setHourlyAthkarEnabled(val);
                    if (!context.mounted) return;
                    await context.read<NotificationService>().scheduleHourlyAthkar(
                          enabled: val,
                          intervalHours: settings.athkarIntervalHours,
                          isArabic: isAr,
                        );
                  },
                ),
                if (settings.hourlyAthkarEnabled)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final hours in [1, 2, 3, 4])
                          ChoiceChip(
                            label: Text(_intervalLabel(hours, isAr)),
                            selected: settings.athkarIntervalHours == hours,
                            selectedColor: isDark
                                ? AppColors.goldLight
                                : AppColors.deepForestOlive,
                            backgroundColor: isDark
                                ? AppColors.nightSurface
                                : AppColors.softCardTint,
                            labelStyle: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: settings.athkarIntervalHours == hours
                                  ? (isDark
                                      ? AppColors.deepForestOliveDark
                                      : AppColors.goldLight)
                                  : textColor,
                            ),
                            onSelected: (_) async {
                              await settings.setAthkarIntervalHours(hours);
                              if (!context.mounted) return;
                              await context
                                  .read<NotificationService>()
                                  .scheduleHourlyAthkar(
                                    enabled: settings.hourlyAthkarEnabled,
                                    intervalHours: hours,
                                    isArabic: isAr,
                                  );
                            },
                          ),
                      ],
                    ),
                  ),
                const Divider(indent: 16, endIndent: 16),

                // Hourly Hadiths
                SwitchListTile(
                  title: Text(
                    isAr ? 'تذكير الأحاديث التلقائي' : 'Auto Hadith Reminders',
                    style: TextStyle(fontWeight: FontWeight.w700, color: textColor),
                  ),
                  subtitle: Text(
                    isAr
                        ? 'حديث نبوي صحيح في إشعارات دورية (:30)'
                        : 'Verified Prophetic Hadiths periodically (:30)',
                    style: TextStyle(fontSize: 12, color: mutedColor),
                  ),
                  activeThumbColor: AppColors.goldLight,
                  value: settings.hourlyHadithEnabled,
                  onChanged: (val) async {
                    await settings.setHourlyHadithEnabled(val);
                    if (!context.mounted) return;
                    await context.read<NotificationService>().scheduleHourlyHadiths(
                          enabled: val,
                          intervalHours: settings.hadithIntervalHours,
                          isArabic: isAr,
                        );
                  },
                ),
                if (settings.hourlyHadithEnabled)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final hours in [1, 2, 3, 4])
                          ChoiceChip(
                            label: Text(_intervalLabel(hours, isAr)),
                            selected: settings.hadithIntervalHours == hours,
                            selectedColor: isDark
                                ? AppColors.goldLight
                                : AppColors.deepForestOlive,
                            backgroundColor: isDark
                                ? AppColors.nightSurface
                                : AppColors.softCardTint,
                            labelStyle: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: settings.hadithIntervalHours == hours
                                  ? (isDark
                                      ? AppColors.deepForestOliveDark
                                      : AppColors.goldLight)
                                  : textColor,
                            ),
                            onSelected: (_) async {
                              await settings.setHadithIntervalHours(hours);
                              if (!context.mounted) return;
                              await context
                                  .read<NotificationService>()
                                  .scheduleHourlyHadiths(
                                    enabled: settings.hourlyHadithEnabled,
                                    intervalHours: hours,
                                    isArabic: isAr,
                                  );
                            },
                          ),
                      ],
                    ),
                  ),
                const Divider(indent: 16, endIndent: 16),

                // Quick Test Buttons Row
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: titleColor,
                            side: const BorderSide(color: AppColors.goldHairline),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                          onPressed: () async {
                            await context
                                .read<NotificationService>()
                                .showTestAlert(
                                  isArabic: isAr,
                                  muezzin: settings.muezzin,
                                );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isAr ? 'تم إرسال تجربة الأذان' : 'Test Adhan sent',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.volume_up_outlined, size: 15),
                          label: Text(
                            isAr ? 'تجربة أذان' : 'Adhan',
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: titleColor,
                            side: const BorderSide(color: AppColors.goldHairline),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                          onPressed: () async {
                            await context
                                .read<NotificationService>()
                                .showTestAthkarNotification(isArabic: isAr);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isAr ? 'تم إرسال تجربة الأذكار' : 'Test Athkar sent',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.spa_outlined, size: 15),
                          label: Text(
                            isAr ? 'تجربة ذكر' : 'Athkar',
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: titleColor,
                            side: const BorderSide(color: AppColors.goldHairline),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                          onPressed: () async {
                            await context
                                .read<NotificationService>()
                                .showTestHadithNotification(isArabic: isAr);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isAr ? 'تم إرسال تجربة الحديث' : 'Test Hadith sent',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.format_quote_rounded, size: 15),
                          label: Text(
                            isAr ? 'تجربة حديث' : 'Hadith',
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const Divider(indent: 16, endIndent: 16),

                // Collapsible Sunnah & Seasonal Reminders
                Builder(
                  builder: (context) {
                    Future<void> syncSpiritual() async {
                      final nafilah =
                          SpiritualTimeCalculator.compute(prayer.schedule);
                      await context
                          .read<NotificationService>()
                          .scheduleSpiritualReminders(
                            fridayKahf: settings.fridayKahfReminder,
                            nightlyMulk: settings.nightlyMulkReminder,
                            lastThird: settings.lastThirdReminder,
                            monThuFasting: settings.monThuFastingReminder,
                            lastThirdTime: nafilah.lastThirdStart,
                            isArabic: isAr,
                          );
                    }

                    return ExpansionTile(
                      shape: const Border(),
                      collapsedShape: const Border(),
                      leading: Icon(Icons.nights_stay_outlined, color: titleColor),
                      title: Text(
                        isAr ? 'تذكيرات السنن والمواسم' : 'Sunnah & Seasonal Reminders',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: textColor,
                        ),
                      ),
                      subtitle: Text(
                        isAr
                            ? 'الكهف • الملك • الثلث الأخير • الإثنين والخميس'
                            : 'Al-Kahf • Al-Mulk • Last Third • Mon/Thu',
                        style: TextStyle(fontSize: 11.5, color: mutedColor),
                      ),
                      children: [
                        SwitchListTile(
                          title: Text(
                            isAr ? 'سورة الكهف يوم الجمعة' : 'Surah Al-Kahf (Friday)',
                            style: TextStyle(fontWeight: FontWeight.w600, color: textColor),
                          ),
                          activeThumbColor: AppColors.goldLight,
                          value: settings.fridayKahfReminder,
                          onChanged: (v) async {
                            await settings.setFridayKahfReminder(v);
                            await syncSpiritual();
                          },
                        ),
                        SwitchListTile(
                          title: Text(
                            isAr ? 'سورة الملك قبل النوم' : 'Surah Al-Mulk (Nightly)',
                            style: TextStyle(fontWeight: FontWeight.w600, color: textColor),
                          ),
                          activeThumbColor: AppColors.goldLight,
                          value: settings.nightlyMulkReminder,
                          onChanged: (v) async {
                            await settings.setNightlyMulkReminder(v);
                            await syncSpiritual();
                          },
                        ),
                        SwitchListTile(
                          title: Text(
                            isAr ? 'الثلث الأخير من الليل والوتر' : 'Last Third & Witr',
                            style: TextStyle(fontWeight: FontWeight.w600, color: textColor),
                          ),
                          activeThumbColor: AppColors.goldLight,
                          value: settings.lastThirdReminder,
                          onChanged: (v) async {
                            await settings.setLastThirdReminder(v);
                            await syncSpiritual();
                          },
                        ),
                        SwitchListTile(
                          title: Text(
                            isAr ? 'صيام الإثنين والخميس' : 'Monday & Thursday Fasting',
                            style: TextStyle(fontWeight: FontWeight.w600, color: textColor),
                          ),
                          activeThumbColor: AppColors.goldLight,
                          value: settings.monThuFastingReminder,
                          onChanged: (v) async {
                            await settings.setMonThuFastingReminder(v);
                            await syncSpiritual();
                          },
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // ── Section 4: Lock-Screen & Home Widgets + Prayer Settings ──
          _SettingsHeader(
            isAr
                ? 'الويدجات وشاشة القفل والمواقيت'
                : 'Widgets, Lock Screen & Prayer Settings',
          ),
          const SizedBox(height: 8),
          SakinaCard(
            padding: const EdgeInsets.all(6),
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(Icons.lock_clock_rounded, color: titleColor),
                  title: Text(
                    isAr
                        ? 'ويدجت الصلاة في شاشة القفل'
                        : 'Lock-Screen Prayer Countdown',
                    style: TextStyle(fontWeight: FontWeight.w800, color: textColor),
                  ),
                  subtitle: Text(
                    isAr
                        ? 'يعرض الصلاة القادمة والعد التنازلي ومواقيت اليوم مباشرة على شاشة القفل'
                        : 'Shows next prayer, live countdown & daily times on your lock screen',
                    style: TextStyle(fontSize: 11.5, color: mutedColor),
                  ),
                  activeThumbColor: AppColors.goldLight,
                  value: settings.lockScreenPrayerWidgetEnabled,
                  onChanged: (val) async {
                    await prayer.setLockScreenPrayerWidget(val);
                  },
                ),
                const Divider(indent: 16, endIndent: 16),
                ExpansionTile(
                  shape: const Border(),
                  collapsedShape: const Border(),
                  leading: Icon(Icons.widgets_outlined, color: titleColor),
                  title: Text(
                    isAr
                        ? 'دليل الـ ٦ ويدجات للشاشة الرئيسية والقفل'
                        : '6 Home & Lock-Screen Widgets Guide',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _WidgetItemLine(
                            title: isAr
                                ? '١. عدّاد الصلاة المختصر (٣×١)'
                                : '1. Compact Live Countdown (3×1)',
                            desc: isAr
                                ? 'عدّ تنازلي مباشر بالساعات والدقائق والثواني.'
                                : 'Live ticking countdown pill for Home & Lock Screen.',
                            textColor: textColor,
                            mutedColor: mutedColor,
                          ),
                          _WidgetItemLine(
                            title: isAr
                                ? '٢. جميع مواقيت اليوم (٤×٢)'
                                : '2. All 5 Prayer Times (4×2)',
                            desc: isAr
                                ? 'المواقيت الخمسة مع تمييز الصلاة القادمة وعدّاد حي.'
                                : 'Full daily schedule with gold highlight & countdown.',
                            textColor: textColor,
                            mutedColor: mutedColor,
                          ),
                          _WidgetItemLine(
                            title: isAr
                                ? '٣. الصلاة القادمة والتاريخ الهجري (٤×٢)'
                                : '3. Next Prayer & Hijri (4×2)',
                            desc: isAr
                                ? 'يعرض المدينة والتاريخ الهجري والخط الزمني للصلوات.'
                                : 'City, Hijri date, and visual prayer timeline.',
                            textColor: textColor,
                            mutedColor: mutedColor,
                          ),
                          _WidgetItemLine(
                            title: isAr ? '٤. حديث اليوم (٤×٢)' : '4. Daily Hadith (4×2)',
                            desc: isAr
                                ? 'حديث نبوي صحيح وموثّق يُفتح بلمسة.'
                                : 'Verified Prophetic Hadith opening on tap.',
                            textColor: textColor,
                            mutedColor: mutedColor,
                          ),
                          _WidgetItemLine(
                            title: isAr ? '٥. آية اليوم (٤×١)' : '5. Daily Ayah (4×1)',
                            desc: isAr
                                ? 'آية قرآنية يومية مع مرجع السورة.'
                                : 'Daily Quran verse with Surah reference.',
                            textColor: textColor,
                            mutedColor: mutedColor,
                          ),
                          _WidgetItemLine(
                            title: isAr
                                ? '٦. الأذكار والتسبيح (٢×٢)'
                                : '6. Athkar & Tasbih (2×2)',
                            desc: isAr
                                ? 'تقدّم ورد الأذكار وعدّاد تسبيح فوري.'
                                : 'Daily Athkar progress and tap-to-count Tasbih.',
                            textColor: textColor,
                            mutedColor: mutedColor,
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: isDark
                                    ? AppColors.goldLight
                                    : AppColors.deepForestOlive,
                                foregroundColor: isDark
                                    ? AppColors.deepForestOliveDark
                                    : AppColors.goldLight,
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () async {
                                HapticFeedback.lightImpact();
                                await Future.wait([
                                  prayer.syncWidgetNow(),
                                  quran.syncDailyAyahWidget(),
                                  athkar.syncWidgetNow(),
                                ]);
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      isAr
                                          ? 'تمت مزامنة جميع الـ ٦ ويدجات وشاشة القفل'
                                          : 'All 6 widgets & lock-screen bar synced',
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.sync_rounded, size: 18),
                              label: Text(
                                isAr ? 'مزامنة جميع الويدجات الآن' : 'Sync All Widgets Now',
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(indent: 16, endIndent: 16),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isAr ? 'طريقة حساب المواقيت' : 'Calculation Method',
                        style: TextStyle(fontWeight: FontWeight.w700, color: textColor),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: settings.calculationMethod.id,
                        isExpanded: true,
                        dropdownColor: isDark
                            ? AppColors.nightCardElevated
                            : AppColors.warmOffWhite,
                        style: TextStyle(
                          fontFamily: isAr ? 'Tajawal' : 'Inter',
                          color: textColor,
                          fontSize: 13.5,
                        ),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: fieldFill,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: AppColors.goldHairline),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: AppColors.goldHairline),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                        items: CalculationMethodOption.all
                            .map((m) => DropdownMenuItem(
                                  value: m.id,
                                  child: Text(
                                    m.label(isArabic: isAr),
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 13.5, color: textColor),
                                  ),
                                ))
                            .toList(),
                        onChanged: (val) async {
                          if (val == null) return;
                          await settings.setCalculationMethod(val);
                          await prayer.onSettingsChanged();
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isAr ? 'تعديل التاريخ الهجري' : 'Hijri Date Offset',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: textColor,
                                  ),
                                ),
                                Text(
                                  prayer.hijriDateFormatted(isArabic: isAr),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.sandWarmGold,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton.filledTonal(
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.softGoldTint,
                            ),
                            onPressed: () async {
                              HapticFeedback.selectionClick();
                              await settings
                                  .setHijriOffset(settings.hijriOffsetDays - 1);
                              await prayer.syncWidgetNow();
                            },
                            icon: Icon(Icons.remove_rounded, color: titleColor),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              '${settings.hijriOffsetDays > 0 ? '+' : ''}${ArabicUtils.formatInt(settings.hijriOffsetDays, arabic: isAr)}',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: titleColor,
                              ),
                            ),
                          ),
                          IconButton.filledTonal(
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.softGoldTint,
                            ),
                            onPressed: () async {
                              HapticFeedback.selectionClick();
                              await settings
                                  .setHijriOffset(settings.hijriOffsetDays + 1);
                              await prayer.syncWidgetNow();
                            },
                            icon: Icon(Icons.add_rounded, color: titleColor),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Divider(indent: 16, endIndent: 16),
                SwitchListTile(
                  title: Text(
                    isAr ? 'اهتزاز المسبحة والأذكار' : 'Tasbih Haptic Feedback',
                    style: TextStyle(fontWeight: FontWeight.w600, color: textColor),
                  ),
                  activeThumbColor: AppColors.goldLight,
                  value: settings.tasbihHapticsEnabled,
                  onChanged: settings.setTasbihHaptics,
                ),
                SwitchListTile(
                  title: Text(
                    isAr ? 'صوت نقر المسبحة' : 'Tasbih Click Sound',
                    style: TextStyle(fontWeight: FontWeight.w600, color: textColor),
                  ),
                  activeThumbColor: AppColors.goldLight,
                  value: settings.tasbihSoundEnabled,
                  onChanged: settings.setTasbihSound,
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // ── Section 5: Updates & About ──
          _SettingsHeader(isAr ? 'التحديثات وحول التطبيق' : 'Updates & About'),
          const SizedBox(height: 8),
          SakinaCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.system_update_rounded, color: titleColor),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAr
                                ? 'الإصدار الحالي: ${updater.currentVersionName}'
                                : 'Current Version: ${updater.currentVersionName}',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: textColor,
                            ),
                          ),
                          Text(
                            updater.statusMessage ??
                                (isAr
                                    ? 'يفحص التطبيق التحديثات تلقائياً عند التشغيل'
                                    : 'Checks automatically for updates on launch'),
                            style: TextStyle(fontSize: 12, color: mutedColor),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (updater.hasUpdate && updater.latestRelease != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.nightSurface
                          : AppColors.pastelSand,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      isAr
                          ? 'الجديد في ${updater.latestRelease!.versionName}:\n${updater.latestRelease!.changelogAr}'
                          : 'What\'s new in ${updater.latestRelease!.versionName}:\n${updater.latestRelease!.changelogEn}',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.5,
                        color: textColor,
                      ),
                    ),
                  ),
                ],
                if (updater.isDownloading) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: updater.downloadProgress / 100.0,
                      minHeight: 7,
                      backgroundColor: isDark
                          ? Colors.white.withValues(alpha: 0.12)
                          : AppColors.softSand,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isDark ? AppColors.goldLight : AppColors.deepForestOlive,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isAr
                        ? 'جارٍ التنزيل: ${ArabicUtils.formatInt(updater.downloadProgress)}٪'
                        : 'Downloading: ${updater.downloadProgress}%',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: titleColor,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: titleColor,
                          side: const BorderSide(color: AppColors.sandWarmGold),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: updater.isChecking || updater.isDownloading
                            ? null
                            : () => updater.checkForUpdates(silent: false),
                        icon: updater.isChecking
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.refresh_rounded, size: 18),
                        label: Text(
                          isAr ? 'التحقق من التحديثات' : 'Check Updates',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    if (updater.hasUpdate && !updater.isDownloading) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: isDark
                                ? AppColors.goldLight
                                : AppColors.deepForestOlive,
                            foregroundColor: isDark
                                ? AppColors.deepForestOliveDark
                                : AppColors.goldLight,
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: updater.startUpdate,
                          icon: const Icon(Icons.download_rounded, size: 18),
                          label: Text(
                            isAr ? 'تنزيل وتثبيت' : 'Install Update',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          // Verified Sources & Attribution Footer
          Center(
            child: Column(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: isDark
                            ? Colors.black.withValues(alpha: 0.35)
                            : AppColors.deepForestOlive.withValues(alpha: 0.16),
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
                const SizedBox(height: 8),
                Text(
                  '${AppStrings.appNameAr} • ${AppStrings.appNameEn}',
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: titleColor,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  AppStrings.taglineAr,
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 14.5,
                    color: AppColors.sandWarmGold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isAr
                      ? 'المصادر المعتمدة: تقويم أم القرى الرسمي • مجمع الملك فهد • Tanzil.net • حصن المسلم • صحيح البخاري ومسلم'
                      : 'Sources: Official Umm Al-Qura • King Fahd Complex • Tanzil.net • Hisn al-Muslim • Bukhari & Muslim',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: mutedColor),
                ),
                const SizedBox(height: 10),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text.rich(
                    TextSpan(
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        letterSpacing: 0.6,
                        color: mutedColor,
                      ),
                      children: [
                        const TextSpan(text: 'Developed by '),
                        TextSpan(
                          text: 'A j',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                            color: isDark
                                ? AppColors.goldLight
                                : AppColors.sandWarmGold,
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

class _SettingsHeader extends StatelessWidget {
  final String text;

  const _SettingsHeader(this.text);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Text(
      text,
      style: TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w800,
        color: isDark ? AppColors.goldLight : AppColors.calmSageGreen,
      ),
    );
  }
}

class _WidgetItemLine extends StatelessWidget {
  final String title;
  final String desc;
  final Color textColor;
  final Color mutedColor;

  const _WidgetItemLine({
    required this.title,
    required this.desc,
    required this.textColor,
    required this.mutedColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
          Text(
            desc,
            style: TextStyle(fontSize: 11.5, color: mutedColor),
          ),
        ],
      ),
    );
  }
}
