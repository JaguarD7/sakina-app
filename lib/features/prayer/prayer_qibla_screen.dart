import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../data/models/prayer_models.dart';
import '../../data/models/spiritual_models.dart';
import '../../providers/adhan_audio_provider.dart';
import '../../providers/mosque_provider.dart';
import '../../providers/prayer_provider.dart';
import '../../providers/settings_provider.dart';
import '../mosque/mosque_silent_screen.dart';
import '../spiritual/occasions_nafilah_screen.dart';
import 'muezzin_picker_screen.dart';
import 'qibla_compass_widget.dart';

class PrayerQiblaScreen extends StatefulWidget {
  const PrayerQiblaScreen({super.key});

  @override
  State<PrayerQiblaScreen> createState() => _PrayerQiblaScreenState();
}

class _PrayerQiblaScreenState extends State<PrayerQiblaScreen> {
  PrayerProvider? _prayerRef;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final prayer = context.read<PrayerProvider>();
      _prayerRef = prayer;
      if (prayer.autoLocation) {
        unawaited(prayer.autoRefreshLocationIfNeeded(requestPermission: true));
        prayer.startLiveQiblaLocationTracking();
      }
    });
  }

  @override
  void dispose() {
    _prayerRef?.stopLiveQiblaLocationTracking();
    super.dispose();
  }

  Future<void> _showCityPicker(
    BuildContext context,
    PrayerProvider prayer,
    bool isAr,
    bool isDark,
  ) async {
    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final mutedColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.68,
          maxChildSize: 0.88,
          builder: (_, controller) => Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.goldHairline,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                child: Text(
                  isAr ? 'اختر المدينة أو التحديد التلقائي' : 'City or Auto GPS',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: titleColor,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                child: Material(
                  color: prayer.autoLocation
                      ? AppColors.mutedChampagneGold.withValues(alpha: 0.20)
                      : (isDark
                          ? AppColors.nightCardElevated
                          : AppColors.softCardTint),
                  borderRadius: BorderRadius.circular(14),
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: AppColors.sandWarmGold),
                    ),
                    leading: const Icon(
                      Icons.gps_fixed_rounded,
                      color: AppColors.sandWarmGold,
                    ),
                    title: Text(
                      isAr
                          ? 'تحديد الموقع تلقائياً عند السفر (GPS)'
                          : 'Auto-Detect Location on Travel (GPS)',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: titleColor,
                      ),
                    ),
                    subtitle: Text(
                      isAr
                          ? 'يتحدّث تلقائياً للمنطقة الجديدة والقبلة بدقة عالية'
                          : 'Automatically updates region, prayers & exact Qibla',
                      style: TextStyle(fontSize: 11.5, color: mutedColor),
                    ),
                    trailing: prayer.autoLocation
                        ? const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.successEmerald,
                          )
                        : null,
                    onTap: () async {
                      Navigator.of(ctx).pop();
                      await prayer.setAutoLocation(true);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: ListView.separated(
                  controller: controller,
                  itemCount: CityOption.presets.length,
                  separatorBuilder: (_, _) => const Divider(indent: 16, endIndent: 16),
                  itemBuilder: (_, i) {
                    final city = CityOption.presets[i];
                    return ListTile(
                      leading: const Icon(
                        Icons.location_on_outlined,
                        color: AppColors.sandWarmGold,
                      ),
                      title: Text(
                        city.label(isArabic: isAr),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? AppColors.nightText
                              : AppColors.deepForestOlive,
                        ),
                      ),
                      subtitle: Text(
                        isAr ? city.countryAr : city.countryEn,
                        style: TextStyle(color: mutedColor),
                      ),
                      onTap: () {
                        prayer.selectCity(city);
                        Navigator.of(ctx).pop();
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  IconData _modeIcon(PrayerAlertMode mode) {
    switch (mode) {
      case PrayerAlertMode.adhan:
        return Icons.volume_up_rounded;
      case PrayerAlertMode.takbeer:
        return Icons.notifications_active_rounded;
      case PrayerAlertMode.notification:
        return Icons.notifications_outlined;
      case PrayerAlertMode.silent:
        return Icons.notifications_off_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final prayer = context.watch<PrayerProvider>();
    final isAr = settings.isArabic;
    final isDark = settings.isDarkMode;
    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final textColor = isDark ? AppColors.nightText : AppColors.darkCharcoal;
    final mutedColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;
    final nextName = prayer.nextPrayer.name;

    return SafeArea(
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isAr ? 'المواقيت والقبلة' : 'Prayer Times & Qibla',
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
                  await settings.setLanguage(isAr ? 'en' : 'ar');
                  await prayer.syncWidgetNow();
                },
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Location Banner
          SakinaCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            borderRadius: 18,
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.softGoldTint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.location_on_rounded,
                    color: titleColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              prayer.cityName(isArabic: isAr),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: isDark
                                    ? AppColors.nightText
                                    : AppColors.deepForestOlive,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: prayer.autoLocation
                                  ? AppColors.successEmerald
                                      .withValues(alpha: 0.16)
                                  : AppColors.softGoldTint,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              prayer.autoLocation
                                  ? (prayer.gpsAccuracyMeters != null
                                      ? (isAr
                                          ? 'تلقائي GPS • ±${ArabicUtils.formatInt(prayer.gpsAccuracyMeters!.round())} م'
                                          : 'Auto GPS • ±${prayer.gpsAccuracyMeters!.round()}m')
                                      : (isAr ? 'تلقائي GPS' : 'Auto GPS'))
                                  : (isAr ? 'يدوي' : 'Manual'),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: prayer.autoLocation
                                    ? AppColors.successEmerald
                                    : titleColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '${settings.calculationMethod.label(isArabic: isAr)} • ${prayer.schedule.source == 'ummulqura' ? (isAr ? 'تقويم أم القرى الرسمي' : 'Official Umm Al-Qura') : prayer.schedule.source == 'aladhan' ? (isAr ? 'محدّث' : 'Live') : (isAr ? 'فلكي محلي' : 'Offline')}',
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
                IconButton(
                  tooltip: isAr ? 'تحديث GPS' : 'Refresh GPS',
                  onPressed: prayer.isRefreshing
                      ? null
                      : () async {
                          final ok = await prayer.refreshLocationWithGps();
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                ok
                                    ? (isAr
                                        ? 'تم تحديث الموقع بنجاح'
                                        : 'Location updated via GPS')
                                    : (isAr
                                        ? 'تعذّر تحديد الموقع تلقائياً — يمكنك اختيار المدينة يدوياً'
                                        : 'GPS unavailable — choose your city manually'),
                              ),
                            ),
                          );
                        },
                  icon: prayer.isRefreshing
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: titleColor,
                          ),
                        )
                      : Icon(
                          Icons.my_location_rounded,
                          color: titleColor,
                          size: 20,
                        ),
                ),
                IconButton(
                  tooltip: isAr ? 'تغيير المدينة' : 'Change City',
                  onPressed: () =>
                      _showCityPicker(context, prayer, isAr, isDark),
                  icon: const Icon(
                    Icons.edit_location_alt_outlined,
                    color: AppColors.sandWarmGold,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Interactive Animated Qibla Compass + Satellite Qibla Line
          QiblaCompassWidget(
            qiblaBearingDeg: prayer.qiblaBearing,
            distanceKm: prayer.distanceToKaabaKm,
            latitude: prayer.latitude,
            longitude: prayer.longitude,
            altitude: prayer.altitude,
            gpsAccuracyMeters: prayer.gpsAccuracyMeters,
            isAutoLocation: prayer.autoLocation,
            isArabic: isAr,
          ),

          const SizedBox(height: 18),

          // Active Muezzin Banner Card
          Consumer<AdhanAudioProvider>(
            builder: (context, adhan, _) {
              final activeMuezzin = settings.muezzin;
              final isPlayingThis = adhan.isMuezzinActive(activeMuezzin.id);
              return SakinaCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                borderRadius: 18,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const MuezzinPickerScreen(),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.softGoldTint,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.mosque_rounded,
                        color: titleColor,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAr ? 'المؤذّن المختار' : 'Active Muezzin',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.sandWarmGold,
                            ),
                          ),
                          Text(
                            activeMuezzin.label(isArabic: isAr),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: isDark
                                  ? AppColors.nightText
                                  : AppColors.deepForestOlive,
                            ),
                          ),
                          Text(
                            settings.useDedicatedFajrAdhan
                                ? (isAr
                                    ? 'الفجر: ${settings.fajrMuezzin.nameAr}'
                                    : 'Fajr: ${settings.fajrMuezzin.nameEn}')
                                : activeMuezzin.location(isArabic: isAr),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: mutedColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      style: IconButton.styleFrom(
                        backgroundColor: isPlayingThis
                            ? AppColors.mutedChampagneGold
                            : AppColors.softGoldTint,
                      ),
                      tooltip: isPlayingThis
                          ? (isAr ? 'إيقاف' : 'Stop')
                          : (isAr ? 'استماع' : 'Preview'),
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        adhan.togglePreview(activeMuezzin);
                      },
                      icon: Icon(
                        isPlayingThis
                            ? Icons.stop_rounded
                            : Icons.play_arrow_rounded,
                        size: 19,
                        color: isPlayingThis
                            ? AppColors.deepForestOliveDark
                            : titleColor,
                      ),
                    ),
                    const SizedBox(width: 6),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: titleColor,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 34),
                      ),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const MuezzinPickerScreen(),
                        ),
                      ),
                      child: Text(
                        isAr ? 'تغيير' : 'Change',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 12),

          // Automatic Mosque Silent Mode Entry Card
          Consumer<MosqueProvider>(
            builder: (context, mosque, _) {
              final active = mosque.enabled && mosque.isSupportedPlatform;
              final silenced = mosque.isSilencedBySakina;
              final badgeText = !mosque.isSupportedPlatform
                  ? (isAr ? 'أندرويد' : 'Android')
                  : silenced
                      ? (isAr ? 'صامت الآن' : 'Silent')
                      : active
                          ? (isAr ? 'مفعّل' : 'On')
                          : (isAr ? 'متوقف' : 'Off');
              final badgeColor = silenced
                  ? AppColors.mutedChampagneGold
                  : active
                      ? AppColors.successEmerald
                      : (isDark ? AppColors.nightMuted : AppColors.mutedOlive);

              return SakinaCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                borderRadius: 18,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const MosqueSilentScreen(),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: silenced
                            ? AppColors.mutedChampagneGold.withValues(alpha: 0.25)
                            : AppColors.softGoldTint,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        silenced
                            ? Icons.notifications_off_rounded
                            : Icons.volume_off_rounded,
                        color: silenced
                            ? AppColors.mutedChampagneGold
                            : titleColor,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAr
                                ? 'الوضع الصامت التلقائي في المسجد'
                                : 'Auto-Silent in Mosque',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: isDark
                                  ? AppColors.nightText
                                  : AppColors.deepForestOlive,
                            ),
                          ),
                          Text(
                            isAr
                                ? 'يتعرّف على المساجد تلقائياً عبر الخرائط ويكتم الجوال'
                                : 'Detects nearby mosques & silences phone automatically',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11.5, color: mutedColor),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: badgeColor.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        badgeText,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: badgeColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(Icons.chevron_right_rounded, color: mutedColor),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 12),

          // Nafilah Times, Ramadan & Islamic Occasions Entry Card
          Builder(
            builder: (context) {
              final nafilah = SpiritualTimeCalculator.compute(prayer.schedule);
              return SakinaCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                borderRadius: 18,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const OccasionsNafilahScreen(),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.softGoldTint,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.nights_stay_rounded,
                        color: titleColor,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAr
                                ? 'أوقات النوافل والمناسبات'
                                : 'Nafilah & Occasions',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: isDark
                                  ? AppColors.nightText
                                  : AppColors.deepForestOlive,
                            ),
                          ),
                          Text(
                            isAr
                                ? 'الضحى: ${ArabicUtils.formatTime(nafilah.duhaStart, isArabic: true)} • الثلث الأخير: ${ArabicUtils.formatTime(nafilah.lastThirdStart, isArabic: true)}'
                                : 'Duha: ${ArabicUtils.formatTime(nafilah.duhaStart, isArabic: false)} • Last 3rd: ${ArabicUtils.formatTime(nafilah.lastThirdStart, isArabic: false)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11.5, color: mutedColor),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: mutedColor),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 18),

          // Adhan & Notification Controller Header
          Row(
            children: [
              Text(
                isAr ? 'مواقيت اليوم والتنبيهات' : 'Today\'s Schedule & Alerts',
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: titleColor,
                ),
              ),
              const Spacer(),
              Text(
                isAr ? 'اضغط على الجرس للتبديل' : 'Tap bell to switch',
                style: TextStyle(
                  fontSize: 11.5,
                  color: mutedColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          ...prayer.schedule.entries.map((entry) {
            final isNext = entry.name == nextName;
            final mode = settings.alertModeFor(entry.name);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SakinaCard(
                color: isNext
                    ? (isDark
                        ? AppColors.deepForestOliveMid
                        : AppColors.deepForestOlive)
                    : (isDark ? AppColors.nightCard : AppColors.softCardTint),
                borderRadius: 18,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isNext
                            ? AppColors.mutedChampagneGold
                            : (isDark
                                ? AppColors.sageLight.withValues(alpha: 0.55)
                                : AppColors.calmSageGreen
                                    .withValues(alpha: 0.45)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.name.label(isArabic: isAr),
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: isNext ? AppColors.pureWhite : textColor,
                            ),
                          ),
                          if (isNext)
                            Text(
                              isAr ? 'الصلاة القادمة' : 'Next Prayer',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.mutedChampagneGold,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      ArabicUtils.formatTime(entry.time, isArabic: isAr),
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: isNext
                            ? AppColors.mutedChampagneGold
                            : titleColor,
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (entry.name.isObligatory)
                      InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () async {
                          HapticFeedback.selectionClick();
                          final nextIdx =
                              (mode.index + 1) % PrayerAlertMode.values.length;
                          final nextMode = PrayerAlertMode.values[nextIdx];
                          await settings.setAlertMode(entry.name, nextMode);
                          await prayer.onSettingsChanged();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 6),
                          decoration: BoxDecoration(
                            color: isNext
                                ? Colors.white.withValues(alpha: 0.12)
                                : AppColors.softGoldTint,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _modeIcon(mode),
                                size: 15,
                                color: mode == PrayerAlertMode.silent
                                    ? (isNext ? Colors.white54 : mutedColor)
                                    : (isNext
                                        ? AppColors.mutedChampagneGold
                                        : titleColor),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                mode.label(isArabic: isAr),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: isNext
                                      ? AppColors.warmOffWhite
                                      : titleColor,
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
          }),
        ],
      ),
    );
  }
}
