import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../core/widgets/share_card_sheet.dart';
import '../../data/models/spiritual_models.dart';
import '../../providers/prayer_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/spiritual_provider.dart';

class OccasionsNafilahScreen extends StatelessWidget {
  const OccasionsNafilahScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final prayer = context.watch<PrayerProvider>();
    final spiritual = context.watch<SpiritualProvider>();
    final isAr = settings.isArabic;
    final isDark = settings.isDarkMode;

    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final textColor = isDark ? AppColors.nightText : AppColors.darkCharcoal;
    final mutedColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;

    final nafilah = SpiritualTimeCalculator.compute(prayer.schedule);
    final isRamadanNow = IslamicOccasionCalculator.isRamadan(
      prayer.now,
      hijriOffset: settings.hijriOffsetDays,
    );
    final isWhiteDayNow = IslamicOccasionCalculator.isWhiteDay(
      prayer.now,
      hijriOffset: settings.hijriOffsetDays,
    );
    final showRamadanPanel = isRamadanNow || spiritual.ramadanPreviewEnabled;
    final occasions = IslamicOccasionCalculator.upcoming(
      prayer.now,
      hijriOffset: settings.hijriOffsetDays,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isAr ? 'أوقات النوافل والمناسبات' : 'Nafilah & Occasions',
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
          if (isWhiteDayNow) ...[
            SakinaCard(
              color: isDark ? AppColors.nightChipSand : AppColors.pastelSand,
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const Icon(
                    Icons.brightness_3_rounded,
                    color: AppColors.mutedChampagneGold,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isAr
                          ? 'اليوم من الأيام البيض المستحب صيامها (١٣–١٤–١٥ هجري)'
                          : 'Today is one of the blessed White Days (13–15 Hijri)',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: textColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Today's Nafilah Times
          Text(
            isAr ? 'أوقات النوافل اليوم' : 'Today\'s Blessed Times',
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: titleColor,
            ),
          ),
          const SizedBox(height: 8),
          SakinaCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                _TimeRow(
                  icon: Icons.wb_sunny_outlined,
                  title: isAr ? 'وقت صلاة الضحى' : 'Duha Prayer Window',
                  subtitle: isAr
                      ? 'من بعد الشروق بـ ١٥ دقيقة حتى قبيل الظهر'
                      : '15 min after sunrise until before Dhuhr',
                  timeText:
                      '${ArabicUtils.formatTime(nafilah.duhaStart, isArabic: isAr)} – ${ArabicUtils.formatTime(nafilah.duhaEnd, isArabic: isAr)}',
                  isDark: isDark,
                ),
                const Divider(indent: 16, endIndent: 16),
                _TimeRow(
                  icon: Icons.nights_stay_outlined,
                  title: isAr ? 'منتصف الليل الشرعي' : 'Islamic Midnight',
                  subtitle: isAr
                      ? 'آخر وقت لصلاة العشاء اختياراً'
                      : 'Recommended end time for Isha prayer',
                  timeText: ArabicUtils.formatTime(
                    nafilah.islamicMidnight,
                    isArabic: isAr,
                  ),
                  isDark: isDark,
                ),
                const Divider(indent: 16, endIndent: 16),
                _TimeRow(
                  icon: Icons.auto_awesome_rounded,
                  title: isAr ? 'الثلث الأخير من الليل' : 'Last Third of Night',
                  subtitle: isAr
                      ? 'وقت النزول الإلهي واستجابة الدعاء والوتر'
                      : 'Blessed hour for Qiyam, Witr, and Dua',
                  timeText: ArabicUtils.formatTime(
                    nafilah.lastThirdStart,
                    isArabic: isAr,
                  ),
                  isDark: isDark,
                  highlight: true,
                ),
                const Divider(indent: 16, endIndent: 16),
                _TimeRow(
                  icon: Icons.volunteer_activism_rounded,
                  title: isAr
                      ? 'آخر ساعة من يوم الجمعة'
                      : 'Last Hour of Friday',
                  subtitle: isAr
                      ? 'ساعة استجابة الدعاء قبل أذان المغرب'
                      : 'Blessed hour of answered Dua before Maghrib',
                  timeText: ArabicUtils.formatTime(
                    nafilah.fridayLastHourStart,
                    isArabic: isAr,
                  ),
                  isDark: isDark,
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Ramadan Mode Panel
          Row(
            children: [
              Expanded(
                child: Text(
                  isAr ? 'وضع رمضان والإفطار' : 'Ramadan Mode',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: titleColor,
                  ),
                ),
              ),
              if (!isRamadanNow)
                TextButton(
                  onPressed: () => spiritual.setRamadanPreviewEnabled(
                    !spiritual.ramadanPreviewEnabled,
                  ),
                  child: Text(
                    spiritual.ramadanPreviewEnabled
                        ? (isAr ? 'إخفاء المعاينة' : 'Hide Preview')
                        : (isAr ? 'معاينة' : 'Preview'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          if (showRamadanPanel)
            SakinaCard(
              gradient: AppColors.heroGradient,
              showArabesque: true,
              padding: const EdgeInsets.all(18),
              borderRadius: 22,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _RamadanTimePill(
                          label: isAr ? 'الإمساك / السحور' : 'Imsak / Suhoor',
                          time: ArabicUtils.formatTime(
                            nafilah.imsak,
                            isArabic: isAr,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _RamadanTimePill(
                          label: isAr ? 'الإفطار (المغرب)' : 'Iftar (Maghrib)',
                          time: ArabicUtils.formatTime(
                            nafilah.iftar,
                            isArabic: isAr,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    '«ذَهَبَ الظَّمَأُ وَابْتَلَّتِ الْعُرُوقُ وَثَبَتَ الْأَجْرُ إِنْ شَاءَ اللَّهُ»',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 19,
                      color: AppColors.pureWhite,
                      height: 1.7,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isAr ? 'دعاء الإفطار • سنن أبي داود' : 'Iftar Dua • Abu Dawud',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.goldLight,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.center,
                    child: TextButton.icon(
                      onPressed: () => ShareCardSheet.show(
                        context,
                        badge: isAr ? 'دعاء الإفطار' : 'Iftar Dua',
                        text:
                            'ذَهَبَ الظَّمَأُ وَابْتَلَّتِ الْعُرُوقُ وَثَبَتَ الْأَجْرُ إِنْ شَاءَ اللَّهُ',
                        subtitle: isAr ? 'سنن أبي داود' : 'Sunan Abi Dawud',
                      ),
                      icon: const Icon(
                        Icons.share_rounded,
                        size: 16,
                        color: AppColors.goldLight,
                      ),
                      label: Text(
                        isAr ? 'مشاركة كبطاقة' : 'Share Card',
                        style: const TextStyle(
                          color: AppColors.goldLight,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            SakinaCard(
              padding: const EdgeInsets.all(14),
              child: Text(
                isAr
                    ? 'يظهر جدول السحور والإفطار تلقائياً مع دخول شهر رمضان المبارك. يمكنك الضغط على «معاينة» لعرضه الآن.'
                    : 'Suhoor & Iftar schedule activates automatically in Ramadan. Tap "Preview" to inspect it now.',
                style: TextStyle(fontSize: 12.5, color: mutedColor),
              ),
            ),

          const SizedBox(height: 18),

          // Upcoming Islamic Occasions Countdown
          Text(
            isAr ? 'المناسبات الإسلامية القادمة' : 'Upcoming Islamic Occasions',
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: titleColor,
            ),
          ),
          const SizedBox(height: 8),
          ...occasions.map(
            (o) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SakinaCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: o.isToday
                            ? AppColors.mutedChampagneGold
                            : AppColors.softGoldTint,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            o.isToday
                                ? (isAr ? 'اليوم' : 'Now')
                                : ArabicUtils.formatInt(
                                    o.daysRemaining,
                                    arabic: isAr,
                                  ),
                            style: TextStyle(
                              fontSize: o.isToday ? 12 : 16,
                              fontWeight: FontWeight.w800,
                              color: o.isToday
                                  ? AppColors.deepForestOliveDark
                                  : titleColor,
                            ),
                          ),
                          if (!o.isToday)
                            Text(
                              isAr ? 'يوم' : 'days',
                              style: TextStyle(fontSize: 10, color: mutedColor),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAr ? o.titleAr : o.titleEn,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: textColor,
                            ),
                          ),
                          Text(
                            isAr ? o.descAr : o.descEn,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11.5, color: mutedColor),
                          ),
                          Text(
                            ArabicUtils.formatGregorianDate(
                              o.gregorianDate,
                              isArabic: isAr,
                            ),
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.sandWarmGold,
                              fontWeight: FontWeight.w600,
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
        ],
      ),
    );
  }
}

class _TimeRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String timeText;
  final bool isDark;
  final bool highlight;

  const _TimeRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.timeText,
    required this.isDark,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final textColor = isDark ? AppColors.nightText : AppColors.darkCharcoal;
    final mutedColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;
    return ListTile(
      leading: Icon(
        icon,
        color: highlight ? AppColors.mutedChampagneGold : titleColor,
      ),
      title: Text(
        title,
        style: TextStyle(fontWeight: FontWeight.w700, color: textColor),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(fontSize: 11.5, color: mutedColor),
      ),
      trailing: Text(
        timeText,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
          color: highlight ? AppColors.mutedChampagneGold : titleColor,
        ),
      ),
    );
  }
}

class _RamadanTimePill extends StatelessWidget {
  final String label;
  final String time;

  const _RamadanTimePill({required this.label, required this.time});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.goldLight.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              color: AppColors.warmOffWhite.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            time,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.goldLight,
            ),
          ),
        ],
      ),
    );
  }
}
