import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../data/models/prayer_models.dart';
import '../../providers/prayer_provider.dart';
import '../../providers/settings_provider.dart';
import 'qibla_compass_widget.dart';

/// Dedicated Qibla Compass & Satellite Qibla Line tab with automatic travel GPS.
class QiblaScreen extends StatelessWidget {
  const QiblaScreen({super.key});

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
                          : 'Automatically updates region & exact Qibla',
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
                  separatorBuilder: (_, _) =>
                      const Divider(indent: 16, endIndent: 16),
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

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final prayer = context.watch<PrayerProvider>();
    final isAr = settings.isArabic;
    final isDark = settings.isDarkMode;
    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final textColor = isDark ? AppColors.nightText : AppColors.darkCharcoal;
    final mutedColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;

    return SafeArea(
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isAr ? 'اتجاه القبلة' : 'Qibla',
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

          // Location & Auto-GPS Banner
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
                    Icons.explore_rounded,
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
                        '${prayer.latitude.toStringAsFixed(5)}°, ${prayer.longitude.toStringAsFixed(5)}°',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: mutedColor,
                          fontFeatures: const [FontFeature.tabularFigures()],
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
                                        ? 'تم تحديث موقع القبلة بنجاح'
                                        : 'Qibla location updated via GPS')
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

          // Full Interactive WGS-84 Qibla Compass + Satellite Qibla Line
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

          const SizedBox(height: 16),

          // Kaaba Info & Precision Calibration Card
          SakinaCard(
            padding: const EdgeInsets.all(16),
            borderRadius: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.verified_outlined,
                      color: AppColors.sandWarmGold,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isAr
                          ? 'دقة الحساب والمعايرة'
                          : 'Calculation Precision & Tips',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: titleColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _InfoStatBox(
                        label: isAr ? 'زاوية القبلة الدقيقة' : 'Exact Bearing',
                        value: isAr
                            ? '${ArabicUtils.formatDigits(prayer.qiblaBearing.toStringAsFixed(2), arabic: true)}°'
                            : '${prayer.qiblaBearing.toStringAsFixed(2)}°',
                        isDark: isDark,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _InfoStatBox(
                        label: isAr ? 'المسافة إلى الكعبة' : 'Distance to Kaaba',
                        value: isAr
                            ? '${ArabicUtils.formatInt(prayer.distanceToKaabaKm.round())} كم'
                            : '${prayer.distanceToKaabaKm.round()} km',
                        isDark: isDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _TipRow(
                  text: isAr
                      ? 'يُحسب الاتجاه تلقائياً بمعادلة WGS-84 الجيوديسية نحو مركز الكعبة المشرفة ويتغيّر فوراً عند السفر.'
                      : 'Calculated via the WGS-84 Vincenty geodesic toward the Holy Kaaba and updates automatically when traveling.',
                  color: textColor,
                ),
                const SizedBox(height: 6),
                _TipRow(
                  text: isAr
                      ? 'للمطابقة البصرية التامة بدون أي تشويش مغناطيسي، بدّل إلى وضع «خط القبلة على الخريطة» بالأعلى.'
                      : 'For zero magnetic drift, switch to the Satellite Qibla Line view above and align with nearby buildings.',
                  color: mutedColor,
                ),
                const SizedBox(height: 6),
                _TipRow(
                  text: isAr
                      ? 'أبعد الجوال عن المعادن والأجهزة الكهربائية، وحرّكه على شكل رقم 8 عند انخفاض الدقة.'
                      : 'Keep away from metal or magnets and trace a figure-8 if sensor accuracy drops.',
                  color: mutedColor,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoStatBox extends StatelessWidget {
  final String label;
  final String value;
  final bool isDark;

  const _InfoStatBox({
    required this.label,
    required this.value,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.nightSurface : AppColors.softCardTint,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.goldHairline.withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: isDark ? AppColors.nightMuted : AppColors.mutedOlive,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: isDark ? AppColors.goldLight : AppColors.deepForestOlive,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _TipRow extends StatelessWidget {
  final String text;
  final Color color;

  const _TipRow({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 5),
          child: Icon(
            Icons.circle,
            size: 5,
            color: AppColors.sandWarmGold,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 12, height: 1.45, color: color),
          ),
        ),
      ],
    );
  }
}
