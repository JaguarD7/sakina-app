import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../data/models/mosque_models.dart';
import '../../providers/mosque_provider.dart';
import '../../providers/prayer_provider.dart';
import '../../providers/settings_provider.dart';
import 'mosque_map_editor_screen.dart';

enum _MosqueMapLayer { streets, satellite, clean }

class MosqueSilentScreen extends StatefulWidget {
  const MosqueSilentScreen({super.key});

  @override
  State<MosqueSilentScreen> createState() => _MosqueSilentScreenState();
}

class _MosqueSilentScreenState extends State<MosqueSilentScreen>
    with WidgetsBindingObserver {
  static const List<int> _radiusPresets = [30, 45, 65, 90];

  // Subtle dark-emerald inverted color matrix so OSM Arabic labels stay crisp
  // while matching Sakina's luxury dark palette.
  static const ColorFilter _darkMapTileFilter = ColorFilter.matrix(<double>[
    -0.78, 0, 0, 0, 221,
    0, -0.75, 0, 0, 225,
    0, 0, -0.78, 0, 226,
    0, 0, 0, 1, 0,
  ]);

  final MapController _mapController = MapController();
  final ScrollController _scrollController = ScrollController();
  MosquePlace? _selectedMosque;
  _MosqueMapLayer _mapLayer = _MosqueMapLayer.streets;
  LatLng? _currentMapCenter;
  bool _showSearchThisArea = false;
  bool _mapReady = false;
  bool _hasCenteredOnUser = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final mosque = context.read<MosqueProvider>();
      final settings = context.read<SettingsProvider>();
      await mosque.refreshStatus();
      if (mosque.enabled && mosque.isAndroid) {
        unawaited(mosque.checkNow());
      }
      if (!mounted) return;
      if (mosque.userLat == null && mosque.hasLocationPermission) {
        final ok = await mosque.scanNearbyMosques(isArabic: settings.isArabic);
        if (ok && mounted && mosque.userLat != null && mosque.userLng != null) {
          _moveMap(LatLng(mosque.userLat!, mosque.userLng!), 15.8);
          _hasCenteredOnUser = true;
        }
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      final mosque = context.read<MosqueProvider>();
      unawaited(mosque.refreshStatus());
      if (mosque.enabled && mosque.isAndroid) {
        unawaited(mosque.checkNow());
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _mapController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _moveMap(LatLng target, double zoom) {
    if (!_mapReady) return;
    try {
      _mapController.move(target, zoom);
    } catch (_) {}
  }

  void _zoomBy(double delta) {
    if (!_mapReady) return;
    try {
      final cam = _mapController.camera;
      final nextZoom = (cam.zoom + delta).clamp(4.0, 20.0);
      _mapController.move(cam.center, nextZoom);
    } catch (_) {}
  }

  void _focusOnMosque(MosquePlace mosquePlace) {
    HapticFeedback.selectionClick();
    setState(() => _selectedMosque = mosquePlace);
    _moveMap(
      LatLng(mosquePlace.latitude, mosquePlace.longitude),
      mosquePlace.hasPolygon ? 18.2 : 17.5,
    );
    if (_scrollController.hasClients && _scrollController.offset > 280) {
      _scrollController.animateTo(
        260,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _openMapEditor(
    MosqueProvider mosque,
    PrayerProvider prayer, {
    MosquePlace? existing,
  }) async {
    final startCenter = existing != null
        ? LatLng(existing.latitude, existing.longitude)
        : (_currentMapCenter ??
            (mosque.userLat != null && mosque.userLng != null
                ? LatLng(mosque.userLat!, mosque.userLng!)
                : LatLng(prayer.latitude, prayer.longitude)));
    final userLoc = mosque.userLat != null && mosque.userLng != null
        ? LatLng(mosque.userLat!, mosque.userLng!)
        : null;

    final saved = await Navigator.of(context).push<MosquePlace>(
      MaterialPageRoute<MosquePlace>(
        builder: (_) => MosqueMapEditorScreen(
          initialCenter: startCenter,
          userLocation: userLoc,
          existingMosque: existing,
        ),
      ),
    );
    if (saved == null || !mounted) return;
    await mosque.saveCustomMosque(saved);
    if (!mounted) return;
    _focusOnMosque(saved);
    final isAr = context.read<SettingsProvider>().isArabic;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isAr
              ? 'تم حفظ «${saved.nameAr}» (${saved.hasPolygon ? 'زوايا مضلّع' : 'دائرة ${ArabicUtils.formatInt(saved.effectiveRadius(mosque.radiusMeters).round())} م'})'
              : 'Saved "${saved.nameEn}" (${saved.hasPolygon ? 'Polygon zone' : '${saved.effectiveRadius(mosque.radiusMeters).round()} m circle'})',
        ),
      ),
    );
  }

  void _onMapPositionChanged(
    MapCamera camera,
    bool hasGesture,
    MosqueProvider mosque,
  ) {
    _currentMapCenter = camera.center;
    if (!hasGesture) return;
    final refLat = mosque.lastScanLat ?? mosque.userLat;
    final refLng = mosque.lastScanLng ?? mosque.userLng;
    if (refLat == null || refLng == null) {
      if (!_showSearchThisArea && mounted) {
        setState(() => _showSearchThisArea = true);
      }
      return;
    }
    final dist = MosqueGeofenceEvaluator.distanceMeters(
      camera.center.latitude,
      camera.center.longitude,
      refLat,
      refLng,
    );
    final shouldShow = dist > 600.0;
    if (shouldShow != _showSearchThisArea && mounted) {
      setState(() => _showSearchThisArea = shouldShow);
    }
  }

  String _formatDistance(double? meters, bool isAr) {
    if (meters == null) return isAr ? 'غير محدّد' : 'Unknown';
    if (meters < 1.0) return isAr ? 'داخل المسجد' : 'Inside mosque';
    if (meters < 1000) {
      final rounded = meters.round();
      return isAr ? '${ArabicUtils.formatInt(rounded)} م' : '$rounded m';
    }
    final km = (meters / 1000.0).toStringAsFixed(1);
    return isAr ? '$km كم' : '$km km';
  }

  String _sourceLabel(MosquePlace m, bool isAr) {
    if (m.isCustom) {
      return m.hasPolygon
          ? (isAr ? 'مضلّع يدوي' : 'Custom Polygon')
          : (isAr ? 'محدد يدوياً' : 'Custom Pin');
    }
    switch (m.source) {
      case 'esri':
        return isAr ? 'خرائط عالمية' : 'Global Maps';
      case 'merged':
        return isAr ? 'مؤكّد من مصدرين' : 'Verified (2 sources)';
      default:
        return isAr ? 'خريطة مفتوحة' : 'OpenStreetMap';
    }
  }

  String _errorMessage(String? code, bool isAr) {
    switch (code) {
      case 'gps_disabled':
        return isAr
            ? 'يرجى تفعيل خدمة الموقع (GPS) أولاً.'
            : 'Please enable GPS location services first.';
      case 'location_denied':
        return isAr
            ? 'تم رفض إذن الموقع — فعّله من إعدادات التطبيق.'
            : 'Location permission denied — enable it in app settings.';
      case 'no_mosques_found':
        return isAr
            ? 'لم يتم العثور على مساجد ضمن ٣ كم — يمكنك تحديد مسجدك يدوياً على الخريطة.'
            : 'No mosques found within 3 km — outline yours manually on the map.';
      default:
        return isAr
            ? 'تعذّر تحديث بيانات المساجد حالياً — حاول مرة أخرى.'
            : 'Could not refresh nearby mosques right now — please try again.';
    }
  }

  Future<void> _showAddCustomDialog(
    BuildContext context,
    MosqueProvider mosque,
    bool isAr,
    bool isDark,
  ) async {
    final controller = TextEditingController();
    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final textColor = isDark ? AppColors.nightText : AppColors.darkCharcoal;
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor:
            isDark ? AppColors.nightCardElevated : AppColors.warmOffWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          isAr ? 'حفظ موقعي الحالي كمسجد' : 'Save Current Location as Mosque',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: titleColor,
            fontSize: 17,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isAr
                  ? 'أدخل اسم المسجد ليتم تفعيل الوضع الصامت تلقائياً عند دخولك محيطه.'
                  : 'Enter the mosque name to silence your phone automatically when entering its radius.',
              style: TextStyle(
                fontSize: 12.5,
                color: isDark ? AppColors.nightMuted : AppColors.mutedOlive,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              style: TextStyle(color: textColor),
              decoration: InputDecoration(
                hintText: isAr ? 'مثال: جامع الحي' : 'e.g. Neighborhood Mosque',
                filled: true,
                fillColor:
                    isDark ? AppColors.nightSurface : AppColors.softCardTint,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.goldHairline),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.goldHairline),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor:
                  isDark ? AppColors.goldLight : AppColors.deepForestOlive,
              foregroundColor:
                  isDark ? AppColors.deepForestOliveDark : AppColors.goldLight,
            ),
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: Text(isAr ? 'حفظ المسجد' : 'Save Mosque'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (result == null || result.isEmpty || !context.mounted) return;
    final ok = await mosque.addCurrentLocationAsMosque(result);
    if (!context.mounted) return;
    if (ok && mosque.customMosques.isNotEmpty) {
      _focusOnMosque(mosque.customMosques.first);
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? (isAr
                  ? 'تم حفظ «$result» في قائمة المساجد'
                  : 'Saved "$result" to your mosque list')
              : _errorMessage(mosque.lastError, isAr),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final mosque = context.watch<MosqueProvider>();
    final prayer = context.read<PrayerProvider>();
    final isAr = settings.isArabic;
    final isDark = settings.isDarkMode;

    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final textColor = isDark ? AppColors.nightText : AppColors.darkCharcoal;
    final mutedColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;
    final mosques = mosque.allMosques;
    final polygonMosques = mosques.where((m) => m.hasPolygon).toList();
    final circleMosques = mosques.where((m) => !m.hasPolygon).toList();

    final hasUserGps = mosque.userLat != null && mosque.userLng != null;
    final initialCenter = hasUserGps
        ? LatLng(mosque.userLat!, mosque.userLng!)
        : LatLng(prayer.latitude, prayer.longitude);

    if (_mapReady && hasUserGps && !_hasCenteredOnUser) {
      _hasCenteredOnUser = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _moveMap(LatLng(mosque.userLat!, mosque.userLng!), 15.8);
      });
    }

    final statusLabel = !mosque.isSupportedPlatform
        ? (isAr ? 'عرض تجريبي (متصفح)' : 'Preview (Web)')
        : mosque.isSilencedBySakina
            ? (isAr
                ? (mosque.isIos
                    ? 'داخل المسجد • ${mosque.activeMosqueName ?? 'وضع المسجد مفعّل'}'
                    : 'صامت الآن • ${mosque.activeMosqueName ?? 'داخل المسجد'}')
                : (mosque.isIos
                    ? 'In Mosque • ${mosque.activeMosqueName ?? 'Mosque Mode On'}'
                    : 'Silenced Now • ${mosque.activeMosqueName ?? 'Inside Mosque'}'))
            : mosque.enabled
                ? (mosque.isServiceRunning
                    ? (isAr
                        ? 'المراقبة نشطة في الخلفية'
                        : 'Monitoring in background')
                    : (isAr
                        ? 'مفعّل — يرجى استكمال الأذونات'
                        : 'Enabled — complete permissions'))
                : (isAr ? 'متوقف حالياً' : 'Currently Off');

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isAr ? 'الوضع الصامت في المسجد' : 'Mosque Auto-Silent',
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
        controller: _scrollController,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 32),
        children: [
          if (!mosque.isSupportedPlatform) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.warningAmber.withValues(alpha: 0.16)
                    : AppColors.pastelSand,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.warningAmber.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    color: AppColors.warningAmber,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isAr
                          ? 'ميزة حارس المسجد تعمل في الخلفية على تطبيقات Android و iPhone فقط. في المتصفح يمكنك استعراض الخريطة والمساجد فقط.'
                          : 'Background Mosque Guard runs on native Android and iPhone apps only. The browser shows map preview only.',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.45,
                        color: textColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ] else if (mosque.isIos) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.nightCardElevated
                    : AppColors.pastelSage,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.sandWarmGold.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.verified_user_outlined,
                    color: AppColors.sandWarmGold,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isAr
                          ? 'حارس المسجد مفعّل على الآيفون (تتبع جغرافي حتى ٢٠ مسجداً قريباً في الخلفية + تنبيه فوري عند الدخول والخروج).\nولتفعيل الصامت/عدم الإزعاج الحقيقي تلقائياً (بسبب قيود Apple): افتح تطبيق الاختصارات ← التحكم التلقائي ← (+) ← الوصول للموقع (المسجد) ← تعيين التركيز إلى «عدم الإزعاج».'
                          : 'Mosque Guard is active on iPhone (native background geofencing for up to 20 nearby mosques + instant entry/exit alerts).\nFor automatic system DND (per Apple rules): Shortcuts → Automation → (+) → Arrive at Mosque → Set Focus to Do Not Disturb.',
                      style: TextStyle(
                        fontSize: 12.2,
                        height: 1.5,
                        color: textColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Hero Status Card + Master Toggle
          SakinaCard(
            gradient: AppColors.heroGradient,
            showArabesque: true,
            padding: const EdgeInsets.all(18),
            borderRadius: 22,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: mosque.isSilencedBySakina
                            ? AppColors.mutedChampagneGold
                            : Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        mosque.isSilencedBySakina
                            ? Icons.notifications_off_rounded
                            : Icons.mosque_rounded,
                        color: mosque.isSilencedBySakina
                            ? AppColors.deepForestOliveDark
                            : AppColors.goldLight,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAr
                                ? 'الوضع الصامت التلقائي'
                                : 'Automatic Mosque Silent',
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.warmOffWhite,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            statusLabel,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: mosque.isSilencedBySakina
                                  ? AppColors.goldLight
                                  : AppColors.whiteMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: mosque.enabled,
                      activeThumbColor: AppColors.goldLight,
                      activeTrackColor:
                          AppColors.mutedChampagneGold.withValues(alpha: 0.45),
                      onChanged: (v) async {
                        HapticFeedback.selectionClick();
                        await mosque.setEnabled(v);
                        if (v && mosques.isEmpty && mounted) {
                          unawaited(mosque.scanNearbyMosques(isArabic: isAr));
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  isAr
                      ? 'يبحث سكينة عن المساجد من مصدرين عالميين (الخرائط التجارية + الخرائط المفتوحة)، ويمكنك رسم حدود أي مسجد بالزوايا أو الدائرة بنفسك.'
                      : 'Sakina searches both commercial global POIs and OpenStreetMap, and lets you outline any mosque manually by corners or circle.',
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.5,
                    color: AppColors.whiteMuted,
                  ),
                ),
                if (mosque.isAndroid && mosque.enabled) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.goldLight.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.radar_rounded,
                          size: 18,
                          color: AppColors.goldLight,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            mosque.nearestMosqueName != null &&
                                    mosque.nearestDistanceMeters != null
                                ? (isAr
                                    ? 'أقرب مسجد: ${mosque.nearestMosqueName} (${_formatDistance(mosque.nearestDistanceMeters, true)})${mosque.lastCheckAccuracy != null ? ' • دقة GPS ±${ArabicUtils.formatInt(mosque.lastCheckAccuracy!.round())} م' : ''}'
                                    : 'Nearest: ${mosque.nearestMosqueName} (${_formatDistance(mosque.nearestDistanceMeters, false)})${mosque.lastCheckAccuracy != null ? ' • ±${mosque.lastCheckAccuracy!.round()}m' : ''}')
                                : (isAr
                                    ? 'جاهز للفحص الفوري — اضغط «فحص الآن» للتأكد داخل المسجد.'
                                    : 'Ready — tap "Check Now" to verify your current zone.'),
                            style: const TextStyle(
                              fontSize: 11.5,
                              height: 1.35,
                              color: AppColors.warmOffWhite,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          style: TextButton.styleFrom(
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.14),
                            foregroundColor: AppColors.goldLight,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: () async {
                            HapticFeedback.lightImpact();
                            final ok = await mosque.checkNow();
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  !ok
                                      ? (isAr
                                          ? 'فعّل إذن الموقع أولاً ثم حاول مجدداً.'
                                          : 'Enable location permission first.')
                                      : mosque.isSilencedBySakina
                                          ? (isAr
                                              ? 'تم رصدك داخل «${mosque.activeMosqueName ?? 'المسجد'}» وتفعيل الصامت بنجاح ✓'
                                              : 'Inside "${mosque.activeMosqueName ?? 'Mosque'}" — Silent mode active ✓')
                                          : (isAr
                                              ? 'تم فحص موقعك بنجاح — أنت حالياً خارج نطاق المساجد المحددة.'
                                              : 'Location checked — currently outside tracked mosque zones.'),
                                ),
                              ),
                            );
                          },
                          child: Text(
                            isAr ? 'فحص الآن' : 'Check',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (mosque.isSilencedBySakina && mosque.isSupportedPlatform) ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.mutedChampagneGold,
                        foregroundColor: AppColors.deepForestOliveDark,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        mosque.restoreSoundNow();
                      },
                      icon: const Icon(Icons.volume_up_rounded, size: 19),
                      label: Text(
                        isAr ? 'إعادة الصوت الآن' : 'Restore Sound Now',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          if (mosque.isSupportedPlatform) ...[
            const SizedBox(height: 18),
            _SectionTitle(
              title: isAr ? 'الأذونات المطلوبة' : 'Required Permissions',
              color: titleColor,
            ),
            const SizedBox(height: 8),
            SakinaCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  _PermissionTile(
                    icon: mosque.isIos
                        ? Icons.notifications_active_outlined
                        : Icons.do_not_disturb_on_outlined,
                    title: mosque.isIos
                        ? (isAr
                            ? 'الإشعارات ووضع التركيز'
                            : 'Notifications & Focus')
                        : (isAr
                            ? 'الوصول إلى عدم الإزعاج'
                            : 'Do Not Disturb Access'),
                    subtitle: mosque.isIos
                        ? (isAr
                            ? 'إشعار فوري عند دخول المسجد وخروجه'
                            : 'Instant alert on mosque entry & exit')
                        : mosque.hasDndPermission
                            ? (isAr ? 'ممنوح وجاهز' : 'Granted & ready')
                            : (isAr
                                ? 'مطلوب لكتم الصوت وإعادته تلقائياً'
                                : 'Required to silence & restore ringer'),
                    granted: mosque.hasDndPermission,
                    isDark: isDark,
                    onTap: mosque.openDndSettings,
                  ),
                  const Divider(indent: 16, endIndent: 16),
                  _PermissionTile(
                    icon: Icons.my_location_rounded,
                    title: isAr
                        ? 'الموقع (السماح طوال الوقت)'
                        : 'Location (Allow all the time)',
                    subtitle: mosque.hasBackgroundLocationPermission
                        ? (isAr ? 'ممنوح في الخلفية' : 'Granted in background')
                        : mosque.hasLocationPermission
                            ? (isAr
                                ? 'ممنوح أثناء الاستخدام — يُفضّل «طوال الوقت»'
                                : 'While in use — "All the time" recommended')
                            : (isAr
                                ? 'مطلوب لاكتشاف دخولك للمسجد'
                                : 'Required to detect mosque entry'),
                    granted: mosque.hasBackgroundLocationPermission,
                    isDark: isDark,
                    onTap: mosque.openAppSettings,
                  ),
                  if (mosque.isAndroid) ...[
                    const Divider(indent: 16, endIndent: 16),
                    _PermissionTile(
                      icon: Icons.notifications_active_outlined,
                      title: isAr
                          ? 'تنبيهات دخول وخروج المسجد'
                          : 'Mosque Entry & Exit Alerts',
                      subtitle: mosque.hasNotificationPermission
                          ? (isAr
                              ? 'مفعّلة — يصلك تنبيه صامت عند الكتم'
                              : 'Enabled — silent banner when muted')
                          : (isAr
                              ? 'مطلوبة لإظهار تنبيه تفعيل الصامت'
                              : 'Required to show auto-silent confirmation'),
                      granted: mosque.hasNotificationPermission,
                      isDark: isDark,
                      onTap: mosque.openNotificationSettings,
                    ),
                    const Divider(indent: 16, endIndent: 16),
                    _PermissionTile(
                      icon: Icons.battery_saver_rounded,
                      title: isAr
                          ? 'استثناء البطارية (بلا قيود)'
                          : 'Battery Optimization (Unrestricted)',
                      subtitle: mosque.isIgnoringBatteryOptimizations
                          ? (isAr
                              ? 'مستثنى — يعمل بثبات في الخلفية'
                              : 'Unrestricted — reliable background guard')
                          : (isAr
                              ? 'مهم جداً حتى لا يوقف النظام المراقبة'
                              : 'Recommended so Android never pauses detection'),
                      granted: mosque.isIgnoringBatteryOptimizations,
                      isDark: isDark,
                      onTap: mosque.requestIgnoreBatteryOptimizations,
                    ),
                  ],
                ],
              ),
            ),
          ],

          const SizedBox(height: 18),

          // Multi-layer Interactive Map (Sakina Map)
          _SectionTitle(
            title: isAr ? 'خريطة سكينة للمساجد' : 'Sakina Mosque Map',
            color: titleColor,
            trailing: TextButton.icon(
              onPressed: mosque.isScanning
                  ? null
                  : () async {
                      HapticFeedback.lightImpact();
                      final ok = await mosque.scanNearbyMosques(isArabic: isAr);
                      if (!context.mounted) return;
                      if (ok &&
                          mosque.userLat != null &&
                          mosque.userLng != null) {
                        setState(() => _showSearchThisArea = false);
                        _moveMap(
                          LatLng(mosque.userLat!, mosque.userLng!),
                          15.8,
                        );
                        _hasCenteredOnUser = true;
                      } else if (!ok) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(_errorMessage(mosque.lastError, isAr)),
                          ),
                        );
                      }
                    },
              icon: mosque.isScanning
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location_rounded, size: 18),
              label: Text(
                mosque.isScanning
                    ? (isAr ? 'جارٍ التحديث...' : 'Scanning...')
                    : (isAr ? 'تحديث الخريطة' : 'Scan Now'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Map Layer Switcher Pills
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _LayerChip(
                  label: isAr ? 'شوارع' : 'Streets',
                  icon: Icons.map_outlined,
                  selected: _mapLayer == _MosqueMapLayer.streets,
                  isDark: isDark,
                  onTap: () => setState(() => _mapLayer = _MosqueMapLayer.streets),
                ),
                const SizedBox(width: 8),
                _LayerChip(
                  label: isAr ? 'قمر صناعي HD' : 'Satellite HD',
                  icon: Icons.satellite_alt_rounded,
                  selected: _mapLayer == _MosqueMapLayer.satellite,
                  isDark: isDark,
                  onTap: () =>
                      setState(() => _mapLayer = _MosqueMapLayer.satellite),
                ),
                const SizedBox(width: 8),
                _LayerChip(
                  label: isAr ? 'سكينة هادئ' : 'Sakina Clean',
                  icon: Icons.layers_outlined,
                  selected: _mapLayer == _MosqueMapLayer.clean,
                  isDark: isDark,
                  onTap: () => setState(() => _mapLayer = _MosqueMapLayer.clean),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          SakinaCard(
            padding: const EdgeInsets.all(10),
            borderRadius: 22,
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: SizedBox(
                    height: 340,
                    width: double.infinity,
                    child: Stack(
                      children: [
                        FlutterMap(
                          mapController: _mapController,
                          options: MapOptions(
                            initialCenter: initialCenter,
                            initialZoom: hasUserGps ? 15.8 : 13.5,
                            minZoom: 4,
                            maxZoom: 20,
                            onMapReady: () {
                              if (!mounted) return;
                              setState(() => _mapReady = true);
                            },
                            onPositionChanged: (cam, hasGesture) =>
                                _onMapPositionChanged(cam, hasGesture, mosque),
                            onTap: (_, _) {
                              if (_selectedMosque != null) {
                                setState(() => _selectedMosque = null);
                              }
                            },
                          ),
                          children: [
                            if (_mapLayer == _MosqueMapLayer.satellite) ...[
                              TileLayer(
                                urlTemplate:
                                    'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
                                userAgentPackageName: 'com.sakina.app.sakina',
                                maxNativeZoom: 19,
                              ),
                              TileLayer(
                                urlTemplate:
                                    'https://services.arcgisonline.com/ArcGIS/rest/services/Reference/World_Boundaries_and_Places/MapServer/tile/{z}/{y}/{x}',
                                userAgentPackageName: 'com.sakina.app.sakina',
                                maxNativeZoom: 19,
                              ),
                            ] else if (_mapLayer == _MosqueMapLayer.streets)
                              TileLayer(
                                urlTemplate:
                                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                userAgentPackageName: 'com.sakina.app.sakina',
                                tileBuilder: isDark
                                    ? (context, tileWidget, tile) =>
                                        ColorFiltered(
                                          colorFilter: _darkMapTileFilter,
                                          child: tileWidget,
                                        )
                                    : null,
                              )
                            else
                              TileLayer(
                                urlTemplate: isDark
                                    ? 'https://a.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}.png'
                                    : 'https://a.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png',
                                userAgentPackageName: 'com.sakina.app.sakina',
                              ),

                            // User-drawn Polygon Mosque Zones
                            if (polygonMosques.isNotEmpty)
                              PolygonLayer(
                                polygons: polygonMosques.map((m) {
                                  final dist = mosque.distanceTo(m);
                                  final inside = dist != null &&
                                      dist <=
                                          MosqueGeofenceEvaluator
                                              .polygonEdgeBufferMeters;
                                  final isSelected =
                                      _selectedMosque?.id == m.id;
                                  final baseColor = inside
                                      ? AppColors.successEmerald
                                      : AppColors.mutedChampagneGold;
                                  return Polygon(
                                    points: m.polygon
                                        .map((p) => LatLng(p.lat, p.lng))
                                        .toList(),
                                    color: baseColor.withValues(
                                      alpha: isSelected ? 0.34 : 0.22,
                                    ),
                                    borderColor: baseColor.withValues(
                                      alpha: isSelected ? 0.98 : 0.85,
                                    ),
                                    borderStrokeWidth: isSelected ? 2.8 : 2.0,
                                  );
                                }).toList(),
                              ),

                            // Real-world meter-scaled circular silent zones
                            if (circleMosques.isNotEmpty)
                              CircleLayer(
                                circles: circleMosques.map((m) {
                                  final effRadius =
                                      m.effectiveRadius(mosque.radiusMeters);
                                  final dist = mosque.distanceTo(m);
                                  final inside =
                                      dist != null && dist <= effRadius;
                                  final isSelected =
                                      _selectedMosque?.id == m.id;
                                  final baseColor = inside
                                      ? AppColors.successEmerald
                                      : (m.isCustom
                                          ? AppColors.mutedChampagneGold
                                          : AppColors.sandWarmGold);
                                  return CircleMarker(
                                    point: LatLng(m.latitude, m.longitude),
                                    radius: effRadius,
                                    useRadiusInMeter: true,
                                    color: baseColor.withValues(
                                      alpha: isSelected ? 0.30 : 0.18,
                                    ),
                                    borderStrokeWidth: isSelected ? 2.4 : 1.6,
                                    borderColor: baseColor.withValues(
                                      alpha: isSelected ? 0.95 : 0.78,
                                    ),
                                  );
                                }).toList(),
                              ),

                            MarkerLayer(
                              markers: [
                                ...mosques.map((m) {
                                  final dist = mosque.distanceTo(m);
                                  final inside = m.hasPolygon
                                      ? (dist != null &&
                                          dist <=
                                              MosqueGeofenceEvaluator
                                                  .polygonEdgeBufferMeters)
                                      : (dist != null &&
                                          dist <=
                                              m.effectiveRadius(
                                                  mosque.radiusMeters));
                                  final isSelected =
                                      _selectedMosque?.id == m.id;
                                  final pinColor = inside
                                      ? AppColors.successEmerald
                                      : (m.isCustom
                                          ? AppColors.mutedChampagneGold
                                          : (isDark
                                              ? AppColors.goldLight
                                              : AppColors.deepForestOlive));
                                  return Marker(
                                    point: LatLng(m.latitude, m.longitude),
                                    width: isSelected ? 48 : 38,
                                    height: isSelected ? 48 : 38,
                                    alignment: Alignment.center,
                                    child: GestureDetector(
                                      onTap: () => _focusOnMosque(m),
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 180),
                                        decoration: BoxDecoration(
                                          color: pinColor,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: AppColors.pureWhite,
                                            width: isSelected ? 3 : 2,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black
                                                  .withValues(alpha: 0.35),
                                              blurRadius: isSelected ? 10 : 6,
                                              offset: const Offset(0, 3),
                                            ),
                                          ],
                                        ),
                                        child: Icon(
                                          m.hasPolygon
                                              ? Icons.pentagon_rounded
                                              : (m.isCustom
                                                  ? Icons.bookmark_rounded
                                                  : Icons.mosque_rounded),
                                          color: (!inside &&
                                                  !m.isCustom &&
                                                  isDark)
                                              ? AppColors.deepForestOliveDark
                                              : AppColors.pureWhite,
                                          size: isSelected ? 22 : 18,
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                                if (hasUserGps)
                                  Marker(
                                    point: LatLng(
                                      mosque.userLat!,
                                      mosque.userLng!,
                                    ),
                                    width: 28,
                                    height: 28,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF2563EB)
                                            .withValues(alpha: 0.24),
                                        shape: BoxShape.circle,
                                      ),
                                      alignment: Alignment.center,
                                      child: Container(
                                        width: 14,
                                        height: 14,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF2563EB),
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: Colors.white,
                                            width: 2.4,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: const Color(0xFF2563EB)
                                                  .withValues(alpha: 0.5),
                                              blurRadius: 8,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),

                        // "Search This Area" Floating Pill
                        if (_showSearchThisArea && _currentMapCenter != null)
                          Positioned(
                            top: 10,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: Material(
                                color: AppColors.deepForestOliveDark
                                    .withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(24),
                                elevation: 4,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(24),
                                  onTap: mosque.isScanning
                                      ? null
                                      : () async {
                                          HapticFeedback.lightImpact();
                                          final c = _currentMapCenter!;
                                          final ok =
                                              await mosque.scanAreaMosques(
                                            latitude: c.latitude,
                                            longitude: c.longitude,
                                          );
                                          if (!mounted) return;
                                          setState(() =>
                                              _showSearchThisArea = false);
                                          if (!ok && context.mounted) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(_errorMessage(
                                                    mosque.lastError, isAr)),
                                              ),
                                            );
                                          }
                                        },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 7,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (mosque.isScanning)
                                          const SizedBox(
                                            width: 13,
                                            height: 13,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: AppColors.goldLight,
                                            ),
                                          )
                                        else
                                          const Icon(
                                            Icons.search_rounded,
                                            size: 16,
                                            color: AppColors.goldLight,
                                          ),
                                        const SizedBox(width: 6),
                                        Text(
                                          isAr
                                              ? 'ابحث عن المساجد هنا'
                                              : 'Search this area',
                                          style: const TextStyle(
                                            color: AppColors.goldLight,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),

                        // Map Zoom & Recenter Overlay Controls
                        PositionedDirectional(
                          top: 10,
                          end: 10,
                          child: Column(
                            children: [
                              _MapControlButton(
                                icon: Icons.add_rounded,
                                isDark: isDark,
                                tooltip: isAr ? 'تكبير' : 'Zoom in',
                                onTap: () => _zoomBy(1),
                              ),
                              const SizedBox(height: 6),
                              _MapControlButton(
                                icon: Icons.remove_rounded,
                                isDark: isDark,
                                tooltip: isAr ? 'تصغير' : 'Zoom out',
                                onTap: () => _zoomBy(-1),
                              ),
                              const SizedBox(height: 6),
                              _MapControlButton(
                                icon: Icons.my_location_rounded,
                                isDark: isDark,
                                tooltip: isAr ? 'موقعي' : 'My location',
                                onTap: () async {
                                  if (mosque.userLat != null &&
                                      mosque.userLng != null) {
                                    _moveMap(
                                      LatLng(
                                        mosque.userLat!,
                                        mosque.userLng!,
                                      ),
                                      16.5,
                                    );
                                  } else {
                                    final ok = await mosque.scanNearbyMosques(
                                      isArabic: isAr,
                                    );
                                    if (ok &&
                                        mosque.userLat != null &&
                                        mosque.userLng != null) {
                                      _moveMap(
                                        LatLng(
                                          mosque.userLat!,
                                          mosque.userLng!,
                                        ),
                                        16.5,
                                      );
                                    }
                                  }
                                },
                              ),
                            ],
                          ),
                        ),

                        // Attribution badge
                        PositionedDirectional(
                          bottom: 6,
                          start: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: (isDark
                                      ? AppColors.nightBg
                                      : AppColors.warmOffWhite)
                                  .withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _mapLayer == _MosqueMapLayer.satellite
                                  ? '© Esri Imagery'
                                  : (_mapLayer == _MosqueMapLayer.clean
                                      ? '© CARTO • OSM'
                                      : '© OpenStreetMap'),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: mutedColor,
                              ),
                            ),
                          ),
                        ),

                        // Selected Mosque Floating Info Card
                        if (_selectedMosque != null)
                          Positioned(
                            left: 10,
                            right: 10,
                            bottom: 28,
                            child: _SelectedMosqueCard(
                              mosque: _selectedMosque!,
                              sourceLabel:
                                  _sourceLabel(_selectedMosque!, isAr),
                              distanceText: _formatDistance(
                                mosque.distanceTo(_selectedMosque!),
                                isAr,
                              ),
                              isInside: _selectedMosque!.hasPolygon
                                  ? ((mosque.distanceTo(_selectedMosque!) ??
                                          double.infinity) <=
                                      MosqueGeofenceEvaluator
                                          .polygonEdgeBufferMeters)
                                  : ((mosque.distanceTo(_selectedMosque!) ??
                                          double.infinity) <=
                                      _selectedMosque!
                                          .effectiveRadius(mosque.radiusMeters)),
                              radiusMeters: _selectedMosque!
                                  .effectiveRadius(mosque.radiusMeters)
                                  .round(),
                              isAr: isAr,
                              isDark: isDark,
                              onEdit: _selectedMosque!.isCustom
                                  ? () => _openMapEditor(
                                        mosque,
                                        prayer,
                                        existing: _selectedMosque,
                                      )
                                  : null,
                              onOpenGoogleMaps: () async {
                                final m = _selectedMosque!;
                                final ok = await mosque.openInGoogleMaps(
                                  m,
                                  isArabic: isAr,
                                );
                                if (!ok && context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        isAr
                                            ? 'الإحداثيات: ${m.latitude.toStringAsFixed(5)}, ${m.longitude.toStringAsFixed(5)}'
                                            : 'Coords: ${m.latitude.toStringAsFixed(5)}, ${m.longitude.toStringAsFixed(5)}',
                                      ),
                                    ),
                                  );
                                }
                              },
                              onClose: () =>
                                  setState(() => _selectedMosque = null),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  mosques.isEmpty
                      ? (isAr
                          ? 'اضغط «تحديث الخريطة» للبحث في المصادر العالمية والمفتوحة، أو حدّد مسجدك يدوياً على الخريطة.'
                          : 'Tap "Scan Now" to search global & open maps, or outline your mosque manually.')
                      : (isAr
                          ? 'تم رصد ${ArabicUtils.formatInt(mosques.length)} مسجد (مصادر مزدوجة) • اضغط على أي مسجد للتأكيد عبر قوقل ماب أو التعديل'
                          : '${mosques.length} mosque(s) tracked (dual-source) • Tap any mosque to verify in Google Maps or edit'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.8,
                    color: mutedColor,
                    fontWeight: FontWeight.w600,
                  ),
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
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () => _openMapEditor(mosque, prayer),
                    icon: const Icon(Icons.pentagon_outlined, size: 19),
                    label: Text(
                      isAr
                          ? 'تحديد مسجد على الخريطة (زوايا أو دائرة)'
                          : 'Outline Mosque on Map (Corners or Circle)',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Controls: Action Mode & Radius
          _SectionTitle(
            title: isAr ? 'إعدادات الكتم والنطاق' : 'Silence Mode & Radius',
            color: titleColor,
          ),
          const SizedBox(height: 8),
          SakinaCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? 'نوع الوضع عند الدخول' : 'Mode on Entry',
                  style:
                      TextStyle(fontWeight: FontWeight.w700, color: textColor),
                ),
                const SizedBox(height: 8),
                Row(
                  children: MosqueSilentAction.values.map((action) {
                    final selected = mosque.actionMode == action;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsetsDirectional.only(
                          end: action == MosqueSilentAction.silent ? 8 : 0,
                        ),
                        child: ChoiceChip(
                          showCheckmark: false,
                          selected: selected,
                          selectedColor: isDark
                              ? AppColors.goldLight
                              : AppColors.deepForestOlive,
                          backgroundColor: isDark
                              ? AppColors.nightSurface
                              : AppColors.softCardTint,
                          label: SizedBox(
                            width: double.infinity,
                            child: Text(
                              action.label(isArabic: isAr),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: selected
                                    ? (isDark
                                        ? AppColors.deepForestOliveDark
                                        : AppColors.goldLight)
                                    : textColor,
                              ),
                            ),
                          ),
                          onSelected: (_) => mosque.setSilentAction(action),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 6),
                Text(
                  mosque.actionMode.description(isArabic: isAr),
                  style: TextStyle(fontSize: 12, color: mutedColor),
                ),
                const SizedBox(height: 14),
                const Divider(),
                const SizedBox(height: 12),
                Text(
                  isAr
                      ? 'النطاق الافتراضي للمساجد المكتشفة (${ArabicUtils.formatInt(mosque.radiusMeters)} متر)'
                      : 'Default Radius for Auto Mosques (${mosque.radiusMeters} m)',
                  style:
                      TextStyle(fontWeight: FontWeight.w700, color: textColor),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _radiusPresets.map((r) {
                    final selected = mosque.radiusMeters == r;
                    return ChoiceChip(
                      label: Text(
                        isAr ? '${ArabicUtils.formatInt(r)} م' : '$r m',
                      ),
                      selected: selected,
                      selectedColor: isDark
                          ? AppColors.goldLight
                          : AppColors.deepForestOlive,
                      backgroundColor: isDark
                          ? AppColors.nightSurface
                          : AppColors.softCardTint,
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? (isDark
                                ? AppColors.deepForestOliveDark
                                : AppColors.goldLight)
                            : textColor,
                      ),
                      onSelected: (_) => mosque.setRadius(r),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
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
                        onPressed: () =>
                            _showAddCustomDialog(context, mosque, isAr, isDark),
                        icon: const Icon(
                          Icons.add_location_alt_outlined,
                          size: 18,
                        ),
                        label: Text(
                          isAr ? 'حفظ موقعي' : 'Save Current Spot',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    if (mosque.isSupportedPlatform) ...[
                      const SizedBox(width: 8),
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
                          onPressed: () async {
                            HapticFeedback.lightImpact();
                            if (!mosque.hasDndPermission) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isAr
                                        ? 'امنح إذن «عدم الإزعاج» أولاً لتجربة الكتم'
                                        : 'Grant Do Not Disturb access first to test',
                                  ),
                                ),
                              );
                              return;
                            }
                            await mosque.testToggleSilent(isArabic: isAr);
                          },
                          icon: Icon(
                            mosque.isSilencedBySakina
                                ? Icons.volume_up_rounded
                                : Icons.volume_off_rounded,
                            size: 18,
                          ),
                          label: Text(
                            mosque.isSilencedBySakina
                                ? (isAr ? 'إلغاء التجربة' : 'Restore')
                                : (isAr ? 'تجربة الصامت' : 'Test Silent'),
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

          // Mosque List
          _SectionTitle(
            title: isAr ? 'المساجد المتعرّف عليها' : 'Tracked Mosques',
            color: titleColor,
          ),
          const SizedBox(height: 8),
          if (mosques.isEmpty)
            SakinaCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(
                    Icons.mosque_outlined,
                    size: 38,
                    color: mutedColor.withValues(alpha: 0.7),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isAr
                        ? 'لا توجد مساجد محفوظة بعد. اضغط «تحديث الخريطة» أو حدّد مسجداً بالزوايا أو الدائرة.'
                        : 'No mosques tracked yet. Tap "Scan Now" or outline one on the map.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: mutedColor, fontSize: 13),
                  ),
                ],
              ),
            )
          else
            SakinaCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: mosques.length,
                separatorBuilder: (_, _) =>
                    const Divider(indent: 16, endIndent: 16),
                itemBuilder: (_, i) {
                  final m = mosques[i];
                  final dist = mosque.distanceTo(m);
                  final inside = m.hasPolygon
                      ? (dist != null &&
                          dist <=
                              MosqueGeofenceEvaluator.polygonEdgeBufferMeters)
                      : (dist != null &&
                          dist <= m.effectiveRadius(mosque.radiusMeters));
                  final isSelected = _selectedMosque?.id == m.id;
                  return ListTile(
                    selected: isSelected,
                    selectedTileColor:
                        AppColors.mutedChampagneGold.withValues(alpha: 0.12),
                    onTap: () => _focusOnMosque(m),
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: inside
                            ? AppColors.mutedChampagneGold
                                .withValues(alpha: 0.25)
                            : AppColors.softGoldTint,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        m.hasPolygon
                            ? Icons.pentagon_outlined
                            : (m.isCustom
                                ? Icons.bookmark_rounded
                                : Icons.mosque_rounded),
                        color: inside
                            ? AppColors.mutedChampagneGold
                            : titleColor,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      m.displayName(isArabic: isAr),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                    subtitle: Text(
                      '${_formatDistance(dist, isAr)} • ${_sourceLabel(m, isAr)}${m.customRadiusMeters != null && !m.hasPolygon ? ' (${ArabicUtils.formatInt(m.customRadiusMeters!.round())} م)' : ''}',
                      style: TextStyle(fontSize: 12, color: mutedColor),
                    ),
                    trailing: m.isCustom
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: isAr ? 'تعديل' : 'Edit',
                                visualDensity: VisualDensity.compact,
                                icon: Icon(
                                  Icons.edit_outlined,
                                  color: titleColor,
                                  size: 20,
                                ),
                                onPressed: () => _openMapEditor(
                                  mosque,
                                  prayer,
                                  existing: m,
                                ),
                              ),
                              IconButton(
                                tooltip: isAr ? 'حذف' : 'Remove',
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: AppColors.warningAmber,
                                  size: 20,
                                ),
                                onPressed: () {
                                  if (_selectedMosque?.id == m.id) {
                                    setState(() => _selectedMosque = null);
                                  }
                                  mosque.removeCustomMosque(m.id);
                                },
                              ),
                            ],
                          )
                        : (inside
                            ? const Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.successEmerald,
                                size: 20,
                              )
                            : Icon(
                                Icons.location_searching_rounded,
                                size: 18,
                                color: mutedColor,
                              )),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _LayerChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _LayerChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? (isDark ? AppColors.goldLight : AppColors.deepForestOlive)
        : (isDark ? AppColors.nightCard : AppColors.softCardElevated);
    final fg = selected
        ? (isDark ? AppColors.deepForestOliveDark : AppColors.goldLight)
        : (isDark ? AppColors.nightText : AppColors.deepForestOlive);
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? Colors.transparent
                  : AppColors.goldHairline.withValues(alpha: 0.7),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: fg),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MapControlButton extends StatelessWidget {
  final IconData icon;
  final bool isDark;
  final String tooltip;
  final VoidCallback onTap;

  const _MapControlButton({
    required this.icon,
    required this.isDark,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: (isDark ? AppColors.nightCard : AppColors.softCardElevated)
          .withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(11),
      elevation: 3,
      shadowColor: Colors.black.withValues(alpha: 0.28),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: onTap,
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(
              icon,
              size: 19,
              color: isDark ? AppColors.goldLight : AppColors.deepForestOlive,
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectedMosqueCard extends StatelessWidget {
  final MosquePlace mosque;
  final String sourceLabel;
  final String distanceText;
  final bool isInside;
  final int radiusMeters;
  final bool isAr;
  final bool isDark;
  final VoidCallback? onEdit;
  final VoidCallback onOpenGoogleMaps;
  final VoidCallback onClose;

  const _SelectedMosqueCard({
    required this.mosque,
    required this.sourceLabel,
    required this.distanceText,
    required this.isInside,
    required this.radiusMeters,
    required this.isAr,
    required this.isDark,
    this.onEdit,
    required this.onOpenGoogleMaps,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final bg = (isDark ? AppColors.nightCardElevated : AppColors.softCardElevated)
        .withValues(alpha: 0.96);
    final textColor = isDark ? AppColors.nightText : AppColors.deepForestOlive;
    final mutedColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;
    final badgeColor =
        isInside ? AppColors.successEmerald : AppColors.sandWarmGold;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: badgeColor.withValues(alpha: 0.55),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  mosque.hasPolygon
                      ? Icons.pentagon_outlined
                      : (mosque.isCustom
                          ? Icons.bookmark_rounded
                          : Icons.mosque_rounded),
                  size: 18,
                  color: badgeColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mosque.displayName(isArabic: isAr),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: textColor,
                      ),
                    ),
                    Text(
                      '$distanceText • $sourceLabel • ${isInside ? (isAr ? 'داخل النطاق' : 'Inside') : (mosque.hasPolygon ? (isAr ? 'مضلّع' : 'Polygon') : '${isAr ? ArabicUtils.formatInt(radiusMeters) : radiusMeters} ${isAr ? 'م' : 'm'}')}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: isInside ? AppColors.successEmerald : mutedColor,
                        fontWeight:
                            isInside ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: onClose,
                icon: Icon(Icons.close_rounded, size: 18, color: mutedColor),
              ),
            ],
          ),
          if (mosque.address != null && mosque.address!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              mosque.address!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10.5, color: mutedColor),
            ),
          ],
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onOpenGoogleMaps,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: textColor,
                    side: const BorderSide(color: AppColors.goldHairline),
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    minimumSize: const Size(0, 32),
                  ),
                  icon: const Icon(Icons.open_in_new_rounded, size: 15),
                  label: Text(
                    isAr ? 'قوقل ماب' : 'Google Maps',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              if (onEdit != null) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onEdit,
                    style: FilledButton.styleFrom(
                      backgroundColor: isDark
                          ? AppColors.goldLight
                          : AppColors.deepForestOlive,
                      foregroundColor: isDark
                          ? AppColors.deepForestOliveDark
                          : AppColors.goldLight,
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      minimumSize: const Size(0, 32),
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 15),
                    label: Text(
                      isAr ? 'تعديل' : 'Edit',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final Color color;
  final Widget? trailing;

  const _SectionTitle({
    required this.title,
    required this.color,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class _PermissionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool granted;
  final bool isDark;
  final VoidCallback onTap;

  const _PermissionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = isDark ? AppColors.nightText : AppColors.darkCharcoal;
    final mutedColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;
    return ListTile(
      leading: Icon(
        icon,
        color: granted ? AppColors.successEmerald : AppColors.warningAmber,
      ),
      title: Text(
        title,
        style: TextStyle(fontWeight: FontWeight.w700, color: textColor),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(fontSize: 12, color: mutedColor),
      ),
      trailing: Icon(
        granted ? Icons.check_circle_rounded : Icons.open_in_new_rounded,
        size: 20,
        color: granted ? AppColors.successEmerald : AppColors.sandWarmGold,
      ),
      onTap: onTap,
    );
  }
}
