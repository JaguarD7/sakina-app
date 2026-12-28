import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../providers/settings_provider.dart';
import '../../providers/spiritual_provider.dart';

class PrayerTrackerScreen extends StatelessWidget {
  const PrayerTrackerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final spiritual = context.watch<SpiritualProvider>();
    final isAr = settings.isArabic;
    final isDark = settings.isDarkMode;
    final today = spiritual.todayLog;
    final history = spiritual.last7DaysLogs;

    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final textColor = isDark ? AppColors.nightText : AppColors.darkCharcoal;
    final mutedColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;
    final pct = (today.completionRatio * 100).round();

    final fardItems = [
      (key: 'fajr', labelAr: 'صلاة الفجر', labelEn: 'Fajr Prayer', icon: Icons.wb_twilight_rounded),
      (key: 'dhuhr', labelAr: 'صلاة الظهر', labelEn: 'Dhuhr Prayer', icon: Icons.wb_sunny_rounded),
      (key: 'asr', labelAr: 'صلاة العصر', labelEn: 'Asr Prayer', icon: Icons.light_mode_rounded),
      (key: 'maghrib', labelAr: 'صلاة المغرب', labelEn: 'Maghrib Prayer', icon: Icons.nights_stay_outlined),
      (key: 'isha', labelAr: 'صلاة العشاء', labelEn: 'Isha Prayer', icon: Icons.nights_stay_rounded),
    ];

    final sunnahItems = [
      (key: 'sunnahRawatib', labelAr: 'السنن الرواتب (١٢ ركعة)', labelEn: 'Sunnah Rawatib (12 Rakaat)', icon: Icons.auto_awesome_rounded),
      (key: 'duha', labelAr: 'صلاة الضحى', labelEn: 'Duha Prayer', icon: Icons.wb_sunny_outlined),
      (key: 'witr', labelAr: 'صلاة الوتر', labelEn: 'Witr Prayer', icon: Icons.bedtime_outlined),
      (key: 'qiyam', labelAr: 'قيام الليل', labelEn: 'Qiyam al-Layl', icon: Icons.star_outline_rounded),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isAr ? 'متتبع الصلوات والسنن' : 'Prayer & Sunnah Tracker',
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
          // Today summary hero
          SakinaCard(
            gradient: AppColors.heroGradient,
            showArabesque: true,
            padding: const EdgeInsets.all(18),
            borderRadius: 22,
            child: Row(
              children: [
                SizedBox(
                  width: 72,
                  height: 72,
                  child: CustomPaint(
                    painter: _TrackerRing(
                      progress: today.completionRatio,
                      track: Colors.white.withValues(alpha: 0.16),
                      fill: AppColors.goldLight,
                    ),
                    child: Center(
                      child: Text(
                        isAr ? '${ArabicUtils.formatInt(pct)}٪' : '$pct%',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.pureWhite,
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
                        isAr ? 'إنجاز اليوم' : 'Today\'s Worship',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.pureWhite,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        isAr
                            ? 'الفروض: ${ArabicUtils.formatInt(today.obligatoryCount)}/٥ • السنن: ${ArabicUtils.formatInt(today.sunnahCount)}/٤'
                            : 'Fard: ${today.obligatoryCount}/5 • Sunnah: ${today.sunnahCount}/4',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.goldLight,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        isAr
                            ? 'سجل خاص ومحفوظ على جهازك فقط'
                            : 'Private log stored locally on your device only',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.warmOffWhite.withValues(alpha: 0.78),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // 7-day history strip
          SakinaCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? 'ملخص آخر ٧ أيام' : 'Last 7 Days',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: titleColor,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: List.generate(history.length, (i) {
                    final log = history[i];
                    final dt = DateTime.now().subtract(Duration(days: 6 - i));
                    final dayShort = _shortWeekday(dt.weekday, isAr);
                    final full = log.obligatoryCount == 5;
                    return Column(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: full
                                ? AppColors.successEmerald
                                : (log.obligatoryCount > 0
                                    ? AppColors.mutedChampagneGold
                                        .withValues(alpha: 0.28)
                                    : (isDark
                                        ? AppColors.nightSurface
                                        : AppColors.softCardTint)),
                            border: Border.all(
                              color: i == 6
                                  ? AppColors.mutedChampagneGold
                                  : AppColors.goldHairline,
                              width: i == 6 ? 1.5 : 0.7,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              ArabicUtils.formatInt(
                                log.obligatoryCount,
                                arabic: isAr,
                              ),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: full ? Colors.white : textColor,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          dayShort,
                          style: TextStyle(fontSize: 10.5, color: mutedColor),
                        ),
                      ],
                    );
                  }),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          Text(
            isAr ? 'الصلوات المفروضة' : 'Obligatory Prayers',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: titleColor,
            ),
          ),
          const SizedBox(height: 8),
          SakinaCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: List.generate(fardItems.length, (i) {
                final item = fardItems[i];
                final checked = today.valueForKey(item.key);
                return Column(
                  children: [
                    CheckboxListTile(
                      value: checked,
                      activeColor: AppColors.successEmerald,
                      secondary: Icon(
                        item.icon,
                        color: checked ? AppColors.successEmerald : titleColor,
                      ),
                      title: Text(
                        isAr ? item.labelAr : item.labelEn,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: textColor,
                        ),
                      ),
                      onChanged: (_) {
                        HapticFeedback.lightImpact();
                        spiritual.toggleWorship(item.key);
                      },
                    ),
                    if (i < fardItems.length - 1)
                      const Divider(indent: 16, endIndent: 16, height: 1),
                  ],
                );
              }),
            ),
          ),

          const SizedBox(height: 18),
          Text(
            isAr ? 'السنن الرواتب والنوافل' : 'Sunnah & Voluntary Prayers',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: titleColor,
            ),
          ),
          const SizedBox(height: 8),
          SakinaCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: List.generate(sunnahItems.length, (i) {
                final item = sunnahItems[i];
                final checked = today.valueForKey(item.key);
                return Column(
                  children: [
                    CheckboxListTile(
                      value: checked,
                      activeColor: AppColors.mutedChampagneGold,
                      checkColor: AppColors.deepForestOliveDark,
                      secondary: Icon(
                        item.icon,
                        color: checked
                            ? AppColors.mutedChampagneGold
                            : mutedColor,
                      ),
                      title: Text(
                        isAr ? item.labelAr : item.labelEn,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: textColor,
                        ),
                      ),
                      onChanged: (_) {
                        HapticFeedback.lightImpact();
                        spiritual.toggleWorship(item.key);
                      },
                    ),
                    if (i < sunnahItems.length - 1)
                      const Divider(indent: 16, endIndent: 16, height: 1),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  String _shortWeekday(int weekday, bool isAr) {
    const ar = ['إث', 'ثل', 'أر', 'خم', 'جم', 'سب', 'أح'];
    const en = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return isAr ? ar[weekday - 1] : en[weekday - 1];
  }
}

class _TrackerRing extends CustomPainter {
  final double progress;
  final Color track;
  final Color fill;

  const _TrackerRing({
    required this.progress,
    required this.track,
    required this.fill,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2 - 4;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.5,
    );
    final sweep = 2 * math.pi * progress.clamp(0.0, 1.0);
    if (sweep > 0.01) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..color = fill
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TrackerRing old) =>
      old.progress != progress || old.track != track || old.fill != fill;
}
