import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../data/models/prayer_models.dart';
import '../../data/models/spiritual_models.dart';
import '../../providers/athkar_provider.dart';
import '../../providers/prayer_provider.dart';
import '../../providers/quran_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/update_provider.dart';
import '../../services/notification_service.dart';

/// Dedicated App Settings & Theme Studio screen.
/// Dark Mode & Language toggles live strictly in the AppBar actions.
class AppSettingsScreen extends StatelessWidget {
  final bool focusThemes;

  const AppSettingsScreen({super.key, this.focusThemes = false});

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
    final palette = context.palette;
    final isAr = settings.isArabic;
    final isDark = settings.isDarkMode;

    return Scaffold(
      backgroundColor: palette.bg,
      appBar: AppBar(
        backgroundColor: palette.isDark ? palette.card : palette.primary,
        foregroundColor: palette.accentLight,
        title: Text(
          focusThemes
              ? (isAr ? 'ثيمات سكينة' : 'Sakina Themes')
              : (isAr ? 'إعدادات التطبيق' : 'App Settings'),
          style: TextStyle(
            fontFamily: isAr ? 'Amiri' : 'Inter',
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: palette.accentLight,
          ),
        ),
        actions: [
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
          const SizedBox(width: 10),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 36),
        children: [
          // ── 1. Theme Studio (4 luxury themes) ──
          _SectionLabel(isAr ? 'المظهر وثيمات سكينة' : 'Sakina Theme Studio'),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.48,
            ),
            itemCount: AppThemeStyle.values.length,
            itemBuilder: (_, i) {
              final style = AppThemeStyle.values[i];
              final selected = settings.themeStyle == style;
              final isRose = style == AppThemeStyle.rose;
              return Material(
                color: palette.card,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    settings.setThemeStyle(style);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: selected ? style.previewPrimary : palette.border,
                        width: selected ? 2.0 : 0.9,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            _SwatchDot(color: style.previewPrimary, size: 18),
                            const SizedBox(width: 4),
                            _SwatchDot(color: style.previewAccent, size: 14),
                            const SizedBox(width: 4),
                            _SwatchDot(
                              color: style.previewBg,
                              size: 14,
                              bordered: true,
                            ),
                            const Spacer(),
                            if (selected)
                              Icon(
                                Icons.check_circle_rounded,
                                color: palette.primary,
                                size: 20,
                              )
                            else if (isRose)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: style.previewPrimary
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  isAr ? 'جديد' : 'New',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    color: style.previewPrimary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const Spacer(),
                        Text(
                          style.label(isArabic: isAr),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.8,
                            fontWeight: FontWeight.w800,
                            color: palette.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          style.subtitle(isArabic: isAr),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: palette.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 20),

          // ── 2. Automatic Notifications & Reminders ──
          _SectionLabel(
            isAr ? 'الإشعارات والتذكيرات التلقائية' : 'Automatic Notifications',
          ),
          const SizedBox(height: 8),
          SakinaCard(
            padding: const EdgeInsets.all(6),
            child: Column(
              children: [
                SwitchListTile(
                  title: Text(
                    isAr ? 'تذكير الأذكار التلقائي' : 'Auto Athkar Reminders',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: palette.text,
                    ),
                  ),
                  subtitle: Text(
                    isAr
                        ? 'إشعار دوري بذكر الله (رأس كل ساعة)'
                        : 'Periodic Dhikr alerts (on the hour)',
                    style: TextStyle(fontSize: 12, color: palette.muted),
                  ),
                  activeThumbColor: palette.accentLight,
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
                            selectedColor: palette.primary,
                            backgroundColor: palette.surface,
                            labelStyle: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: settings.athkarIntervalHours == hours
                                  ? (palette.isDark
                                      ? palette.primaryDark
                                      : Colors.white)
                                  : palette.text,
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
                SwitchListTile(
                  title: Text(
                    isAr ? 'تذكير الأحاديث التلقائي' : 'Auto Hadith Reminders',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: palette.text,
                    ),
                  ),
                  subtitle: Text(
                    isAr
                        ? 'حديث نبوي صحيح في إشعارات دورية (:30)'
                        : 'Verified Prophetic Hadiths periodically (:30)',
                    style: TextStyle(fontSize: 12, color: palette.muted),
                  ),
                  activeThumbColor: palette.accentLight,
                  value: settings.hourlyHadithEnabled,
                  onChanged: (val) async {
                    await settings.setHourlyHadithEnabled(val);
                    if (!context.mounted) return;
                    await context
                        .read<NotificationService>()
                        .scheduleHourlyHadiths(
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
                            selectedColor: palette.primary,
                            backgroundColor: palette.surface,
                            labelStyle: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: settings.hadithIntervalHours == hours
                                  ? (palette.isDark
                                      ? palette.primaryDark
                                      : Colors.white)
                                  : palette.text,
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: palette.primary,
                                side: BorderSide(color: palette.border),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                              ),
                              onPressed: () async {
                                final ok = await context
                                    .read<NotificationService>()
                                    .showTestAlert(
                                      isArabic: isAr,
                                      muezzin: settings.muezzin,
                                    );
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      ok
                                          ? (isAr
                                              ? 'تم إرسال تجربة الأذان الآن ✓'
                                              : 'Test Adhan sent ✓')
                                          : (isAr
                                              ? 'الإشعارات معطّلة — فعّلها من إعدادات الجوال ← سكينة ← الإشعارات'
                                              : 'Notifications blocked — enable in Settings → Sakina → Notifications'),
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(
                                Icons.volume_up_outlined,
                                size: 15,
                              ),
                              label: Text(
                                isAr ? 'تجربة أذان' : 'Adhan',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: palette.primary,
                                side: BorderSide(color: palette.border),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                              ),
                              onPressed: () async {
                                final ok = await context
                                    .read<NotificationService>()
                                    .showTestAthkarNotification(isArabic: isAr);
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      ok
                                          ? (isAr
                                              ? 'تم إرسال تجربة الأذكار ✓'
                                              : 'Test Athkar sent ✓')
                                          : (isAr
                                              ? 'الإشعارات معطّلة — فعّلها من إعدادات الجوال ← سكينة ← الإشعارات'
                                              : 'Notifications blocked — enable in Settings → Sakina → Notifications'),
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.spa_outlined, size: 15),
                              label: Text(
                                isAr ? 'تجربة ذكر' : 'Athkar',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: palette.primary,
                                side: BorderSide(color: palette.border),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                              ),
                              onPressed: () async {
                                final ok = await context
                                    .read<NotificationService>()
                                    .showTestHadithNotification(isArabic: isAr);
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      ok
                                          ? (isAr
                                              ? 'تم إرسال تجربة الحديث ✓'
                                              : 'Test Hadith sent ✓')
                                          : (isAr
                                              ? 'الإشعارات معطّلة — فعّلها من إعدادات الجوال ← سكينة ← الإشعارات'
                                              : 'Notifications blocked — enable in Settings → Sakina → Notifications'),
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(
                                Icons.format_quote_rounded,
                                size: 15,
                              ),
                              label: Text(
                                isAr ? 'تجربة حديث' : 'Hadith',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.tonalIcon(
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                  horizontal: 10,
                                ),
                              ),
                              onPressed: () async {
                                final ok = await context
                                    .read<NotificationService>()
                                    .scheduleTestAdhanInSeconds(
                                      seconds: 5,
                                      isArabic: isAr,
                                      muezzin: settings.muezzin,
                                    );
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      ok
                                          ? (isAr
                                              ? 'سيصدح الأذان بعد ٥ ثوانٍ — اقفل الشاشة للتجربة'
                                              : 'Adhan fires in 5s — lock your screen to test')
                                          : (isAr
                                              ? 'فعّل إذن الإشعارات من إعدادات الجوال أولاً'
                                              : 'Enable notifications permission first'),
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.lock_clock_rounded, size: 16),
                              label: Text(
                                isAr
                                    ? 'أذان بعد ٥ ثوانٍ (اقفل الشاشة)'
                                    : '5s Lock-Screen Adhan Test',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          FutureBuilder<int>(
                            future: context
                                .read<NotificationService>()
                                .getPendingCount(),
                            builder: (context, snap) {
                              final count = snap.data;
                              if (count == null) {
                                return const SizedBox.shrink();
                              }
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.surface,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: palette.border),
                                ),
                                child: Text(
                                  isAr
                                      ? '${ArabicUtils.formatInt(count)} مجدول'
                                      : '$count queued',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: palette.muted,
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Divider(indent: 16, endIndent: 16),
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
                      leading: Icon(
                        Icons.nights_stay_outlined,
                        color: palette.primary,
                      ),
                      title: Text(
                        isAr
                            ? 'تذكيرات السنن والمواسم'
                            : 'Sunnah & Seasonal Reminders',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: palette.text,
                        ),
                      ),
                      subtitle: Text(
                        isAr
                            ? 'الكهف • الملك • الثلث الأخير • الإثنين والخميس'
                            : 'Al-Kahf • Al-Mulk • Last Third • Mon/Thu',
                        style: TextStyle(fontSize: 11.5, color: palette.muted),
                      ),
                      children: [
                        SwitchListTile(
                          title: Text(
                            isAr
                                ? 'سورة الكهف يوم الجمعة'
                                : 'Surah Al-Kahf (Friday)',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: palette.text,
                            ),
                          ),
                          activeThumbColor: palette.accentLight,
                          value: settings.fridayKahfReminder,
                          onChanged: (v) async {
                            await settings.setFridayKahfReminder(v);
                            await syncSpiritual();
                          },
                        ),
                        SwitchListTile(
                          title: Text(
                            isAr
                                ? 'سورة الملك قبل النوم'
                                : 'Surah Al-Mulk (Nightly)',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: palette.text,
                            ),
                          ),
                          activeThumbColor: palette.accentLight,
                          value: settings.nightlyMulkReminder,
                          onChanged: (v) async {
                            await settings.setNightlyMulkReminder(v);
                            await syncSpiritual();
                          },
                        ),
                        SwitchListTile(
                          title: Text(
                            isAr
                                ? 'الثلث الأخير من الليل والوتر'
                                : 'Last Third & Witr',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: palette.text,
                            ),
                          ),
                          activeThumbColor: palette.accentLight,
                          value: settings.lastThirdReminder,
                          onChanged: (v) async {
                            await settings.setLastThirdReminder(v);
                            await syncSpiritual();
                          },
                        ),
                        SwitchListTile(
                          title: Text(
                            isAr
                                ? 'صيام الإثنين والخميس'
                                : 'Monday & Thursday Fasting',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: palette.text,
                            ),
                          ),
                          activeThumbColor: palette.accentLight,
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

          // ── 3. Calculation Method & Hijri Offset ──
          _SectionLabel(
            isAr ? 'حساب المواقيت والتقويم الهجري' : 'Calculation & Hijri Date',
          ),
          const SizedBox(height: 8),
          SakinaCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? 'طريقة حساب المواقيت' : 'Calculation Method',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: palette.text,
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: settings.calculationMethod.id,
                  isExpanded: true,
                  dropdownColor: palette.cardElevated,
                  style: TextStyle(
                    fontFamily: isAr ? 'Tajawal' : 'Inter',
                    color: palette.text,
                    fontSize: 13.5,
                  ),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: palette.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: palette.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: palette.border),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  items: CalculationMethodOption.all
                      .map(
                        (m) => DropdownMenuItem(
                          value: m.id,
                          child: Text(
                            m.label(isArabic: isAr),
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: palette.text,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) async {
                    if (val == null) return;
                    await settings.setCalculationMethod(val);
                    await prayer.onSettingsChanged();
                  },
                ),
                const SizedBox(height: 14),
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
                              color: palette.text,
                            ),
                          ),
                          Text(
                            prayer.hijriDateFormatted(isArabic: isAr),
                            style: TextStyle(
                              fontSize: 12,
                              color: palette.accent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      style: IconButton.styleFrom(
                        backgroundColor: palette.surface,
                      ),
                      onPressed: () async {
                        HapticFeedback.selectionClick();
                        await settings
                            .setHijriOffset(settings.hijriOffsetDays - 1);
                        await prayer.syncWidgetNow();
                      },
                      icon: Icon(Icons.remove_rounded, color: palette.primary),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        '${settings.hijriOffsetDays > 0 ? '+' : ''}${ArabicUtils.formatInt(settings.hijriOffsetDays, arabic: isAr)}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: palette.primary,
                        ),
                      ),
                    ),
                    IconButton.filledTonal(
                      style: IconButton.styleFrom(
                        backgroundColor: palette.surface,
                      ),
                      onPressed: () async {
                        HapticFeedback.selectionClick();
                        await settings
                            .setHijriOffset(settings.hijriOffsetDays + 1);
                        await prayer.syncWidgetNow();
                      },
                      icon: Icon(Icons.add_rounded, color: palette.primary),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // ── 4. Reading & Tasbih Preferences ──
          _SectionLabel(
            isAr ? 'القرآن والمسبحة' : 'Quran & Tasbih Preferences',
          ),
          const SizedBox(height: 8),
          SakinaCard(
            padding: const EdgeInsets.all(6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
                  child: Row(
                    children: [
                      Text(
                        isAr ? 'حجم خط المصحف' : 'Quran Font Size',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: palette.text,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        ArabicUtils.formatInt(
                          settings.quranFontSize.round(),
                          arabic: isAr,
                        ),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: palette.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                Slider(
                  min: 18,
                  max: 38,
                  divisions: 20,
                  value: settings.quranFontSize.clamp(18.0, 38.0),
                  activeColor: palette.primary,
                  inactiveColor: palette.surface,
                  onChanged: settings.setQuranFontSize,
                ),
                Container(
                  margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: palette.border, width: 0.7),
                  ),
                  child: Directionality(
                    textDirection: TextDirection.rtl,
                    child: Text(
                      'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'KFGQPCHafs',
                        fontFamilyFallback: const ['Amiri'],
                        fontSize: settings.quranFontSize,
                        height: 1.7,
                        color: palette.text,
                      ),
                    ),
                  ),
                ),
                const Divider(indent: 16, endIndent: 16),
                SwitchListTile(
                  title: Text(
                    isAr ? 'اهتزاز المسبحة والأذكار' : 'Tasbih Haptic Feedback',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: palette.text,
                    ),
                  ),
                  activeThumbColor: palette.accentLight,
                  value: settings.tasbihHapticsEnabled,
                  onChanged: settings.setTasbihHaptics,
                ),
                SwitchListTile(
                  title: Text(
                    isAr ? 'صوت نقر المسبحة' : 'Tasbih Click Sound',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: palette.text,
                    ),
                  ),
                  activeThumbColor: palette.accentLight,
                  value: settings.tasbihSoundEnabled,
                  onChanged: settings.setTasbihSound,
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // ── 5. Lock-Screen & 6 Home Widgets ──
          _SectionLabel(
            isAr ? 'الويدجات وشاشة القفل' : 'Widgets & Lock Screen',
          ),
          const SizedBox(height: 8),
          SakinaCard(
            padding: const EdgeInsets.all(6),
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(
                    Icons.lock_clock_rounded,
                    color: palette.primary,
                  ),
                  title: Text(
                    isAr
                        ? 'ويدجت الصلاة في شاشة القفل'
                        : 'Lock-Screen Prayer Countdown',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: palette.text,
                    ),
                  ),
                  subtitle: Text(
                    isAr
                        ? 'يعرض الصلاة القادمة والعد التنازلي ومواقيت اليوم مباشرة على شاشة القفل'
                        : 'Shows next prayer, live countdown & daily times on your lock screen',
                    style: TextStyle(fontSize: 11.5, color: palette.muted),
                  ),
                  activeThumbColor: palette.accentLight,
                  value: settings.lockScreenPrayerWidgetEnabled,
                  onChanged: (val) async {
                    await prayer.setLockScreenPrayerWidget(val);
                  },
                ),
                const Divider(indent: 16, endIndent: 16),
                ExpansionTile(
                  shape: const Border(),
                  collapsedShape: const Border(),
                  leading: Icon(Icons.widgets_outlined, color: palette.primary),
                  title: Text(
                    isAr
                        ? 'دليل الـ ٦ ويدجات للشاشة الرئيسية والقفل'
                        : '6 Home & Lock-Screen Widgets Guide',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: palette.text,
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
                          ),
                          _WidgetItemLine(
                            title: isAr
                                ? '٢. جميع مواقيت اليوم (٤×٢)'
                                : '2. All 5 Prayer Times (4×2)',
                            desc: isAr
                                ? 'المواقيت الخمسة مع تمييز الصلاة القادمة وعدّاد حي.'
                                : 'Full daily schedule with highlight & countdown.',
                          ),
                          _WidgetItemLine(
                            title: isAr
                                ? '٣. الصلاة القادمة والتاريخ الهجري (٤×٢)'
                                : '3. Next Prayer & Hijri (4×2)',
                            desc: isAr
                                ? 'يعرض المدينة والتاريخ الهجري والخط الزمني للصلوات.'
                                : 'City, Hijri date, and visual prayer timeline.',
                          ),
                          _WidgetItemLine(
                            title: isAr
                                ? '٤. حديث اليوم (٤×٢)'
                                : '4. Daily Hadith (4×2)',
                            desc: isAr
                                ? 'حديث نبوي صحيح وموثّق يُفتح بلمسة.'
                                : 'Verified Prophetic Hadith opening on tap.',
                          ),
                          _WidgetItemLine(
                            title: isAr
                                ? '٥. آية اليوم (٤×١)'
                                : '5. Daily Ayah (4×1)',
                            desc: isAr
                                ? 'آية قرآنية يومية مع مرجع السورة.'
                                : 'Daily Quran verse with Surah reference.',
                          ),
                          _WidgetItemLine(
                            title: isAr
                                ? '٦. الأذكار والتسبيح (٢×٢)'
                                : '6. Athkar & Tasbih (2×2)',
                            desc: isAr
                                ? 'تقدّم ورد الأذكار وعدّاد تسبيح فوري.'
                                : 'Daily Athkar progress and tap-to-count Tasbih.',
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: palette.primary,
                                foregroundColor: palette.isDark
                                    ? palette.primaryDark
                                    : Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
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
                                isAr
                                    ? 'مزامنة جميع الويدجات الآن'
                                    : 'Sync All Widgets Now',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // ── 6. Updates & About ──
          _SectionLabel(isAr ? 'التحديثات وحول التطبيق' : 'Updates & About'),
          const SizedBox(height: 8),
          SakinaCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.system_update_rounded, color: palette.primary),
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
                              color: palette.text,
                            ),
                          ),
                          Text(
                            updater.statusMessage ??
                                (isAr
                                    ? 'يفحص التطبيق التحديثات تلقائياً عند التشغيل'
                                    : 'Checks automatically for updates on launch'),
                            style: TextStyle(
                              fontSize: 12,
                              color: palette.muted,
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
                      color: palette.surface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      isAr
                          ? 'الجديد في ${updater.latestRelease!.versionName}:\n${updater.latestRelease!.changelogAr}'
                          : 'What\'s new in ${updater.latestRelease!.versionName}:\n${updater.latestRelease!.changelogEn}',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.5,
                        color: palette.text,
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
                      backgroundColor: palette.surface,
                      valueColor: AlwaysStoppedAnimation<Color>(palette.primary),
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
                      color: palette.primary,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: palette.primary,
                          side: BorderSide(color: palette.accent),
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
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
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
                            backgroundColor: palette.primary,
                            foregroundColor: palette.isDark
                                ? palette.primaryDark
                                : Colors.white,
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
                const SizedBox(height: 14),
                const Divider(),
                const SizedBox(height: 10),
                Text(
                  isAr
                      ? 'المصادر المعتمدة: تقويم أم القرى الرسمي • مجمع الملك فهد • Tanzil.net • حصن المسلم • صحيح البخاري ومسلم'
                      : 'Sources: Official Umm Al-Qura • King Fahd Complex • Tanzil.net • Hisn al-Muslim • Bukhari & Muslim',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: palette.muted),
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
                const SizedBox(height: 2),
                Text(
                  '${AppStrings.appNameAr} • v${updater.currentVersionName}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: palette.muted.withValues(alpha: 0.8),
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

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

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

class _SwatchDot extends StatelessWidget {
  final Color color;
  final double size;
  final bool bordered;

  const _SwatchDot({
    required this.color,
    this.size = 16,
    this.bordered = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: bordered
            ? Border.all(color: Colors.grey.withValues(alpha: 0.45), width: 0.8)
            : null,
      ),
    );
  }
}

class _WidgetItemLine extends StatelessWidget {
  final String title;
  final String desc;

  const _WidgetItemLine({required this.title, required this.desc});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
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
              color: palette.text,
            ),
          ),
          Text(
            desc,
            style: TextStyle(fontSize: 11.5, color: palette.muted),
          ),
        ],
      ),
    );
  }
}
