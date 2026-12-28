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
import '../spiritual/khatmah_screen.dart';
import '../spiritual/names_of_allah_screen.dart';
import '../spiritual/occasions_nafilah_screen.dart';
import '../spiritual/offline_quran_audio_screen.dart';
import '../spiritual/prayer_tracker_screen.dart';
import '../spiritual/ruqyah_screen.dart';
import '../spiritual/zakat_calculator_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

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

    return SafeArea(
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 32),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isAr ? 'المزيد والإعدادات' : 'More & Settings',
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
                  await settings.setLanguage(next);
                  if (!context.mounted) return;
                  await Future.wait([
                    prayer.syncWidgetNow(),
                    quran.syncDailyAyahWidget(),
                    athkar.syncWidgetNow(),
                    context.read<NotificationService>().scheduleHourlyAthkar(
                          enabled: settings.hourlyAthkarEnabled,
                          intervalHours: settings.athkarIntervalHours,
                          isArabic: next == 'ar',
                        ),
                  ]);
                },
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Language Selector
          _SettingsHeader(
            isAr ? 'اللغة (العربية أساسية)' : 'Language (Arabic Primary)',
          ),
          const SizedBox(height: 8),
          SakinaCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(Icons.language_rounded, color: titleColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    isAr ? 'لغة التطبيق' : 'App Language',
                    style: TextStyle(fontWeight: FontWeight.w700, color: textColor),
                  ),
                ),
                ChoiceChip(
                  label: const Text('العربية'),
                  selected: isAr,
                  selectedColor:
                      isDark ? AppColors.goldLight : AppColors.deepForestOlive,
                  backgroundColor:
                      isDark ? AppColors.nightSurface : AppColors.softCardTint,
                  labelStyle: TextStyle(
                    color: isAr
                        ? (isDark
                            ? AppColors.deepForestOliveDark
                            : AppColors.pureWhite)
                        : textColor,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) async {
                    await settings.setLanguage('ar');
                    if (!context.mounted) return;
                    await Future.wait([
                      prayer.syncWidgetNow(),
                      quran.syncDailyAyahWidget(),
                      athkar.syncWidgetNow(),
                      context.read<NotificationService>().scheduleHourlyAthkar(
                            enabled: settings.hourlyAthkarEnabled,
                            intervalHours: settings.athkarIntervalHours,
                            isArabic: true,
                          ),
                    ]);
                  },
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('English'),
                  selected: !isAr,
                  selectedColor:
                      isDark ? AppColors.goldLight : AppColors.deepForestOlive,
                  backgroundColor:
                      isDark ? AppColors.nightSurface : AppColors.softCardTint,
                  labelStyle: TextStyle(
                    color: !isAr
                        ? (isDark
                            ? AppColors.deepForestOliveDark
                            : AppColors.pureWhite)
                        : textColor,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) async {
                    await settings.setLanguage('en');
                    if (!context.mounted) return;
                    await Future.wait([
                      prayer.syncWidgetNow(),
                      quran.syncDailyAyahWidget(),
                      athkar.syncWidgetNow(),
                      context.read<NotificationService>().scheduleHourlyAthkar(
                            enabled: settings.hourlyAthkarEnabled,
                            intervalHours: settings.athkarIntervalHours,
                            isArabic: false,
                          ),
                    ]);
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Appearance (Light / Dark Mode)
          _SettingsHeader(
            isAr ? 'المظهر والوضع الليلي' : 'Appearance & Dark Mode',
          ),
          const SizedBox(height: 8),
          SakinaCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(
                  isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                  color: titleColor,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    isAr ? 'مظهر التطبيق' : 'App Theme',
                    style: TextStyle(fontWeight: FontWeight.w700, color: textColor),
                  ),
                ),
                ChoiceChip(
                  avatar: Icon(
                    Icons.light_mode_rounded,
                    size: 16,
                    color: !isDark ? AppColors.pureWhite : mutedColor,
                  ),
                  label: Text(isAr ? 'فاتح' : 'Light'),
                  selected: !isDark,
                  selectedColor: AppColors.deepForestOlive,
                  backgroundColor:
                      isDark ? AppColors.nightSurface : AppColors.softCardTint,
                  labelStyle: TextStyle(
                    color: !isDark ? AppColors.pureWhite : textColor,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => settings.setDarkMode(false),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  avatar: Icon(
                    Icons.dark_mode_rounded,
                    size: 16,
                    color: isDark ? AppColors.deepForestOliveDark : mutedColor,
                  ),
                  label: Text(isAr ? 'داكن' : 'Dark'),
                  selected: isDark,
                  selectedColor: AppColors.goldLight,
                  backgroundColor:
                      isDark ? AppColors.nightSurface : AppColors.softCardTint,
                  labelStyle: TextStyle(
                    color: isDark ? AppColors.deepForestOliveDark : textColor,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => settings.setDarkMode(true),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Calculation Method
          _SettingsHeader(isAr ? 'حساب المواقيت والتقويم الهجري' : 'Prayer & Hijri Calendar'),
          const SizedBox(height: 8),
          SakinaCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? 'طريقة الحساب' : 'Calculation Method',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: settings.calculationMethod.id,
                  isExpanded: true,
                  dropdownColor:
                      isDark ? AppColors.nightCardElevated : AppColors.warmOffWhite,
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
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                const SizedBox(height: 16),
                const Divider(),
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
                          const SizedBox(height: 2),
                          Text(
                            prayer.hijriDateFormatted(isArabic: isAr),
                            style: const TextStyle(
                              fontSize: 12.5,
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
                        await settings.setHijriOffset(settings.hijriOffsetDays - 1);
                        await prayer.syncWidgetNow();
                      },
                      icon: Icon(Icons.remove_rounded, color: titleColor),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        '${settings.hijriOffsetDays > 0 ? '+' : ''}${ArabicUtils.formatInt(settings.hijriOffsetDays, arabic: isAr)}',
                        style: TextStyle(
                          fontSize: 16,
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
                        await settings.setHijriOffset(settings.hijriOffsetDays + 1);
                        await prayer.syncWidgetNow();
                      },
                      icon: Icon(Icons.add_rounded, color: titleColor),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Organized Voices: Muezzin & Quran Reciter
          _SettingsHeader(
            isAr
                ? 'المؤذّن وقارئ القرآن (قوائم مرتّبة)'
                : 'Muezzin & Quran Reciter (Organized)',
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

              return Column(
                children: [
                  SakinaCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    borderRadius: 18,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const MuezzinPickerScreen(),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.softGoldTint,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.mosque_rounded,
                            color: titleColor,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isAr
                                    ? 'المؤذّن وصوت الأذان (${ArabicUtils.formatInt(MuezzinVoice.available.length)})'
                                    : 'Muezzin & Adhan (${MuezzinVoice.available.length})',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.sandWarmGold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                activeMuezzin.label(isArabic: isAr),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  color: textColor,
                                ),
                              ),
                              Text(
                                settings.useDedicatedFajrAdhan
                                    ? (isAr
                                        ? 'الفجر: ${activeFajr.nameAr}'
                                        : 'Fajr: ${activeFajr.nameEn}')
                                    : activeMuezzin.location(isArabic: isAr),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: mutedColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton.filledTonal(
                          style: IconButton.styleFrom(
                            backgroundColor: isMuezzinPlaying
                                ? AppColors.mutedChampagneGold
                                : AppColors.softGoldTint,
                          ),
                          tooltip: isMuezzinPlaying
                              ? (isAr ? 'إيقاف' : 'Stop')
                              : (isAr ? 'استماع للأذان' : 'Preview Adhan'),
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
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.chevron_right_rounded, color: mutedColor),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  SakinaCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    borderRadius: 18,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const QariPickerScreen(),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.softGoldTint,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.record_voice_over_rounded,
                            color: titleColor,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isAr
                                    ? 'قارئ القرآن الكريم (${ArabicUtils.formatInt(QariVoice.available.length)})'
                                    : 'Quran Reciter (${QariVoice.available.length})',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.sandWarmGold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isAr ? activeQari.nameAr : activeQari.nameEn,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  color: textColor,
                                ),
                              ),
                              Text(
                                activeQari.category.label(isArabic: isAr),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: mutedColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton.filledTonal(
                          style: IconButton.styleFrom(
                            backgroundColor: isQariPreviewing
                                ? AppColors.mutedChampagneGold
                                : AppColors.softGoldTint,
                          ),
                          tooltip: isQariPreviewing
                              ? (isAr ? 'إيقاف مؤقت' : 'Pause')
                              : (isAr ? 'تجربة الصوت' : 'Preview'),
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            final fatiha = quran.surahByNumber(1);
                            if (fatiha != null) {
                              quran.playSurah(
                                fatiha,
                                autoAdvanceNextSurah: false,
                              );
                            }
                          },
                          icon: Icon(
                            isQariPreviewing
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            color: isQariPreviewing
                                ? AppColors.deepForestOliveDark
                                : titleColor,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.chevron_right_rounded, color: mutedColor),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 18),

          // Automatic In-App Updates Card
          _SettingsHeader(
            isAr ? 'تحديثات التطبيق التلقائية' : 'Automatic App Updates',
          ),
          const SizedBox(height: 8),
          SakinaCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.system_update_rounded,
                      color: titleColor,
                    ),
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
                                    ? 'يفحص التطبيق التحديثات الجديدة تلقائياً عند التشغيل'
                                    : 'Checks automatically for new updates on launch'),
                            style: TextStyle(
                              fontSize: 12,
                              color: mutedColor,
                            ),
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

          const SizedBox(height: 18),

          // Notifications & Haptics
          _SettingsHeader(isAr ? 'التنبيهات والتجربة' : 'Alerts & Feedback'),
          const SizedBox(height: 8),
          SakinaCard(
            padding: const EdgeInsets.all(6),
            child: Column(
              children: [
                SwitchListTile(
                  title: Text(
                    isAr ? 'اهتزاز المسبحة والأذكار' : 'Tasbih Haptic Feedback',
                    style: TextStyle(fontWeight: FontWeight.w600, color: textColor),
                  ),
                  activeThumbColor: AppColors.goldLight,
                  value: settings.tasbihHapticsEnabled,
                  onChanged: settings.setTasbihHaptics,
                ),
                const Divider(indent: 16, endIndent: 16),
                SwitchListTile(
                  title: Text(
                    isAr ? 'صوت نقر المسبحة' : 'Tasbih Click Sound',
                    style: TextStyle(fontWeight: FontWeight.w600, color: textColor),
                  ),
                  activeThumbColor: AppColors.goldLight,
                  value: settings.tasbihSoundEnabled,
                  onChanged: settings.setTasbihSound,
                ),
                const Divider(indent: 16, endIndent: 16),
                SwitchListTile(
                  title: Text(
                    isAr
                        ? 'تذكير الأذكار كل ساعة'
                        : 'Hourly Athkar Reminder',
                    style: TextStyle(fontWeight: FontWeight.w700, color: textColor),
                  ),
                  subtitle: Text(
                    isAr
                        ? 'إشعار دوري بذكر الله (يعمل حتى في الخلفية)'
                        : 'Recurring remembrance alerts in the background',
                    style: TextStyle(fontSize: 12, color: mutedColor),
                  ),
                  activeThumbColor: AppColors.goldLight,
                  value: settings.hourlyAthkarEnabled,
                  onChanged: (val) async {
                    await settings.setHourlyAthkarEnabled(val);
                    if (!context.mounted) return;
                    await context
                        .read<NotificationService>()
                        .scheduleHourlyAthkar(
                          enabled: val,
                          intervalHours: settings.athkarIntervalHours,
                          isArabic: isAr,
                        );
                  },
                ),
                if (settings.hourlyAthkarEnabled) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final hours in [1, 2, 3])
                          ChoiceChip(
                            label: Text(
                              isAr
                                  ? (hours == 1
                                      ? 'كل ساعة'
                                      : hours == 2
                                          ? 'كل ساعتين'
                                          : 'كل ٣ ساعات')
                                  : 'Every ${hours}h',
                            ),
                            selected: settings.athkarIntervalHours == hours,
                            selectedColor: isDark
                                ? AppColors.goldLight
                                : AppColors.deepForestOlive,
                            backgroundColor: isDark
                                ? AppColors.nightSurface
                                : AppColors.softCardTint,
                            labelStyle: TextStyle(
                              fontSize: 12,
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
                ],
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  leading: Icon(
                    Icons.notifications_active_outlined,
                    color: titleColor,
                  ),
                  title: Text(
                    isAr ? 'إرسال تنبيه صلاة تجريبي' : 'Send Test Prayer Alert',
                    style: TextStyle(fontWeight: FontWeight.w700, color: textColor),
                  ),
                  trailing: Icon(Icons.chevron_right_rounded, color: mutedColor),
                  onTap: () async {
                    final activeMuezzin = settings.muezzin;
                    await context.read<NotificationService>().showTestAlert(
                          isArabic: isAr,
                          muezzin: activeMuezzin,
                        );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isAr
                              ? 'تم إرسال إشعار تجريبي بصوت ${activeMuezzin.nameAr}'
                              : 'Test Adhan alert sent (${activeMuezzin.nameEn})',
                        ),
                      ),
                    );
                  },
                ),
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  leading: Icon(
                    Icons.spa_outlined,
                    color: titleColor,
                  ),
                  title: Text(
                    isAr ? 'إرسال تذكير أذكار تجريبي' : 'Send Test Athkar Reminder',
                    style: TextStyle(fontWeight: FontWeight.w700, color: textColor),
                  ),
                  trailing: Icon(Icons.chevron_right_rounded, color: mutedColor),
                  onTap: () async {
                    await context
                        .read<NotificationService>()
                        .showTestAthkarNotification(isArabic: isAr);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isAr
                              ? 'تم إرسال تذكير الأذكار التجريبي'
                              : 'Test Athkar reminder sent',
                        ),
                      ),
                    );
                  },
                ),
                const Divider(indent: 16, endIndent: 16),
                Consumer<MosqueProvider>(
                  builder: (context, mosque, _) => ListTile(
                    leading: Icon(
                      mosque.isSilencedBySakina
                          ? Icons.notifications_off_rounded
                          : Icons.mosque_outlined,
                      color: titleColor,
                    ),
                    title: Text(
                      isAr
                          ? 'الوضع الصامت التلقائي في المسجد'
                          : 'Auto-Silent in Mosque',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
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
                                  : 'Silence phone automatically on mosque entry'),
                      style: TextStyle(fontSize: 12, color: mutedColor),
                    ),
                    trailing:
                        Icon(Icons.chevron_right_rounded, color: mutedColor),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const MosqueSilentScreen(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Seasonal & Sunnah Reminders
          _SettingsHeader(
            isAr ? 'تذكيرات السنن والمواسم' : 'Sunnah & Seasonal Reminders',
          ),
          const SizedBox(height: 8),
          Builder(
            builder: (context) {
              Future<void> syncSpiritual() async {
                final nafilah = SpiritualTimeCalculator.compute(prayer.schedule);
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

              return SakinaCard(
                padding: const EdgeInsets.all(6),
                child: Column(
                  children: [
                    SwitchListTile(
                      title: Text(
                        isAr ? 'سورة الكهف يوم الجمعة' : 'Surah Al-Kahf (Friday)',
                        style: TextStyle(fontWeight: FontWeight.w600, color: textColor),
                      ),
                      subtitle: Text(
                        isAr ? 'كل جمعة الساعة ٩:٠٠ صباحاً' : 'Fridays at 9:00 AM',
                        style: TextStyle(fontSize: 11.5, color: mutedColor),
                      ),
                      activeThumbColor: AppColors.goldLight,
                      value: settings.fridayKahfReminder,
                      onChanged: (v) async {
                        await settings.setFridayKahfReminder(v);
                        await syncSpiritual();
                      },
                    ),
                    const Divider(indent: 16, endIndent: 16),
                    SwitchListTile(
                      title: Text(
                        isAr ? 'سورة الملك قبل النوم' : 'Surah Al-Mulk (Nightly)',
                        style: TextStyle(fontWeight: FontWeight.w600, color: textColor),
                      ),
                      subtitle: Text(
                        isAr ? 'يومياً الساعة ١٠:٠٠ مساءً' : 'Daily at 10:00 PM',
                        style: TextStyle(fontSize: 11.5, color: mutedColor),
                      ),
                      activeThumbColor: AppColors.goldLight,
                      value: settings.nightlyMulkReminder,
                      onChanged: (v) async {
                        await settings.setNightlyMulkReminder(v);
                        await syncSpiritual();
                      },
                    ),
                    const Divider(indent: 16, endIndent: 16),
                    SwitchListTile(
                      title: Text(
                        isAr ? 'الثلث الأخير من الليل والوتر' : 'Last Third of Night & Witr',
                        style: TextStyle(fontWeight: FontWeight.w600, color: textColor),
                      ),
                      subtitle: Text(
                        isAr
                            ? 'يُحسب تلقائياً حسب موقعك'
                            : 'Calculated automatically for your city',
                        style: TextStyle(fontSize: 11.5, color: mutedColor),
                      ),
                      activeThumbColor: AppColors.goldLight,
                      value: settings.lastThirdReminder,
                      onChanged: (v) async {
                        await settings.setLastThirdReminder(v);
                        await syncSpiritual();
                      },
                    ),
                    const Divider(indent: 16, endIndent: 16),
                    SwitchListTile(
                      title: Text(
                        isAr ? 'صيام الإثنين والخميس' : 'Monday & Thursday Fasting',
                        style: TextStyle(fontWeight: FontWeight.w600, color: textColor),
                      ),
                      subtitle: Text(
                        isAr ? 'تذكير مساء الأحد والأربعاء' : 'Sunday & Wednesday evenings',
                        style: TextStyle(fontSize: 11.5, color: mutedColor),
                      ),
                      activeThumbColor: AppColors.goldLight,
                      value: settings.monThuFastingReminder,
                      onChanged: (v) async {
                        await settings.setMonThuFastingReminder(v);
                        await syncSpiritual();
                      },
                    ),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 18),

          // Sakina Tools Quick Access
          _SettingsHeader(isAr ? 'أدوات سكينة' : 'Sakina Tools'),
          const SizedBox(height: 8),
          SakinaCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                for (final item in <({IconData icon, String ar, String en, Widget screen})>[
                  (icon: Icons.bookmark_added_outlined, ar: 'خطّة ختمة القرآن', en: 'Khatmah Planner', screen: const KhatmahScreen()),
                  (icon: Icons.fact_check_outlined, ar: 'متتبع الصلوات والسنن', en: 'Prayer & Sunnah Tracker', screen: const PrayerTrackerScreen()),
                  (icon: Icons.nights_stay_outlined, ar: 'أوقات النوافل والمناسبات', en: 'Nafilah & Occasions', screen: const OccasionsNafilahScreen()),
                  (icon: Icons.auto_awesome_rounded, ar: 'أسماء الله الحسنى', en: '99 Names of Allah', screen: const NamesOfAllahScreen()),
                  (icon: Icons.shield_outlined, ar: 'الرقية الشرعية', en: 'Ruqyah', screen: const RuqyahScreen()),
                  (icon: Icons.calculate_outlined, ar: 'حاسبة الزكاة', en: 'Zakat Calculator', screen: const ZakatCalculatorScreen()),
                  (icon: Icons.download_for_offline_outlined, ar: 'التلاوات بدون إنترنت', en: 'Offline Recitations', screen: const OfflineQuranAudioScreen()),
                ])
                  ListTile(
                    leading: Icon(item.icon, color: titleColor),
                    title: Text(
                      isAr ? item.ar : item.en,
                      style: TextStyle(fontWeight: FontWeight.w700, color: textColor),
                    ),
                    trailing: Icon(Icons.chevron_right_rounded, color: mutedColor),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => item.screen),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Android Home Screen Widgets Guide
          _SettingsHeader(
            isAr ? 'ودجات الشاشة الرئيسية (Android)' : 'Android Home Screen Widgets',
          ),
          const SizedBox(height: 8),
          SakinaCard(
            gradient: AppColors.heroGradient,
            showArabesque: true,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr
                      ? 'ثبّت ودجات سَكِينَة على شاشتك الرئيسية:'
                      : 'Add Sakina Widgets to your Home Screen:',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.mutedChampagneGold,
                  ),
                ),
                const SizedBox(height: 10),
                _GuideStep(
                  number: '1',
                  text: isAr
                      ? 'اضغط مطولاً على أي مساحة فارغة في الشاشة الرئيسية لهاتفك.'
                      : 'Long-press any empty space on your Android home screen.',
                ),
                _GuideStep(
                  number: '2',
                  text: isAr
                      ? 'اختر "الودجات / Widgets" ثم ابحث عن "سكينة".'
                      : 'Select "Widgets" and scroll to "Sakina".',
                ),
                _GuideStep(
                  number: '3',
                  text: isAr
                      ? 'اختر بين: الصلاة القادمة (٤×٢)، آية اليوم (٤×١)، أو ورد الأذكار والتسبيح (٢×٢).'
                      : 'Drag Next Prayer (4×2), Daily Ayah (4×1), or Athkar & Tasbih (2×2).',
                ),
                const SizedBox(height: 12),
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
                                ? 'تمت مزامنة جميع الودجات بنجاح'
                                : 'All Home Screen Widgets synced',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.sync_rounded),
                    label: Text(
                      isAr ? 'مزامنة الودجات الآن' : 'Sync Widgets Now',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          // Verified Sources Footer
          Center(
            child: Column(
              children: [
                Container(
                  width: 52,
                  height: 52,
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
                const SizedBox(height: 10),
                Text(
                  '${AppStrings.appNameAr} • ${AppStrings.appNameEn}',
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: titleColor,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  AppStrings.taglineAr,
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 15,
                    color: AppColors.sandWarmGold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  isAr
                      ? 'المصادر المعتمدة: تقويم أم القرى الرسمي (ummulqura.org.sa) • مجمع الملك فهد • Tanzil.net • حصن المسلم • البخاري ومسلم'
                      : 'Sources: Official Umm Al-Qura Calendar (ummulqura.org.sa) • King Fahd Complex • Tanzil.net • Hisn al-Muslim • Bukhari & Muslim',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: mutedColor,
                  ),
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

class _GuideStep extends StatelessWidget {
  final String number;
  final String text;

  const _GuideStep({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.mutedChampagneGold,
            ),
            child: Center(
              child: Text(
                number,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppColors.deepForestOliveDark,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppColors.warmOffWhite,
                fontSize: 13,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
