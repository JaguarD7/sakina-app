import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../services/compass_bridge.dart';
import '../../services/prayer_service.dart';

enum _QiblaViewMode { compass, satelliteLine }

/// Precision True-North Qibla compass powered by:
/// - Exact WGS-84 Vincenty inverse geodesic bearing to the Holy Kaaba
/// - Android's hardware-fused `TYPE_ROTATION_VECTOR` + altitude-aware `GeomagneticField`
/// - Passive magnetometer µT interference detection & tilt warnings
/// - 0.0° magnetic-error Satellite Qibla Line verification view
class QiblaCompassWidget extends StatefulWidget {
  final double qiblaBearingDeg;
  final double distanceKm;
  final double latitude;
  final double longitude;
  final double altitude;
  final double? gpsAccuracyMeters;
  final bool isAutoLocation;
  final bool isArabic;

  const QiblaCompassWidget({
    super.key,
    required this.qiblaBearingDeg,
    required this.distanceKm,
    required this.latitude,
    required this.longitude,
    this.altitude = 0.0,
    this.gpsAccuracyMeters,
    this.isAutoLocation = true,
    required this.isArabic,
  });

  @override
  State<QiblaCompassWidget> createState() => _QiblaCompassWidgetState();
}

class _QiblaCompassWidgetState extends State<QiblaCompassWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  final MapController _mapController = MapController();
  final PrayerService _prayerService = PrayerService();
  StreamSubscription<CompassReading>? _compassSub;

  _QiblaViewMode _viewMode = _QiblaViewMode.compass;
  bool _mapReady = false;

  double? _headingDeg; // Normalized 0..360°
  double _unwrappedHeading = 0.0; // Continuous unwrapped angle (no 359->0 snap)
  double? _sinAvg;
  double? _cosAvg;
  int _accuracy = 3; // 3=High, 2=Medium, 1=Low, 0=Unreliable
  double _fieldStrengthUt = 45.0;
  double _tiltDeg = 0.0;
  bool _hasSensor = true;
  bool _isFused = false;
  bool _wasAligned = false;
  bool _needsPermissionGesture = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    _needsPermissionGesture = CompassBridge.needsUserGesture;
    if (!_needsPermissionGesture) {
      _startCompassStream();
    }
  }

  @override
  void didUpdateWidget(covariant QiblaCompassWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Restart compass stream whenever user moves ~1km (>0.01°) so declination updates immediately.
    if (!_needsPermissionGesture &&
        ((oldWidget.latitude - widget.latitude).abs() > 0.01 ||
            (oldWidget.longitude - widget.longitude).abs() > 0.01 ||
            (oldWidget.altitude - widget.altitude).abs() > 150.0)) {
      _compassSub?.cancel();
      _startCompassStream();
    }
    if (_mapReady &&
        _viewMode == _QiblaViewMode.satelliteLine &&
        ((oldWidget.latitude - widget.latitude).abs() > 0.0005 ||
            (oldWidget.longitude - widget.longitude).abs() > 0.0005)) {
      try {
        _mapController.move(LatLng(widget.latitude, widget.longitude), 18.2);
      } catch (_) {}
    }
  }

  Future<void> _enableIosCompass() async {
    final granted = await CompassBridge.requestPermission();
    if (!mounted) return;
    if (granted) {
      setState(() => _needsPermissionGesture = false);
      _startCompassStream();
    } else {
      setState(() => _hasSensor = false);
    }
  }

  void _startCompassStream() {
    try {
      _compassSub = CompassBridge.stream(
        latitude: widget.latitude,
        longitude: widget.longitude,
        altitude: widget.altitude,
      ).listen(
        (CompassReading reading) {
          final raw = reading.heading;
          if (raw.isNaN) return;

          // Circular low-pass filter (sin/cos vector smoothing)
          final rad = raw * math.pi / 180.0;
          const alpha = 0.22;
          if (_sinAvg == null || _cosAvg == null) {
            _sinAvg = math.sin(rad);
            _cosAvg = math.cos(rad);
          } else {
            _sinAvg = _sinAvg! * (1 - alpha) + math.sin(rad) * alpha;
            _cosAvg = _cosAvg! * (1 - alpha) + math.cos(rad) * alpha;
          }
          final smoothed =
              (math.atan2(_sinAvg!, _cosAvg!) * 180.0 / math.pi + 360.0) % 360.0;

          // Unwrap heading continuously to eliminate 359° <-> 0° flip artifacts
          if (_headingDeg == null) {
            _unwrappedHeading = smoothed;
          } else {
            final currentMod = ((_unwrappedHeading % 360.0) + 360.0) % 360.0;
            final delta = _angularDiff(currentMod, smoothed);
            _unwrappedHeading += delta;
          }

          final diff = _angularDiff(smoothed, widget.qiblaBearingDeg).abs();
          final aligned = diff <= 2.0;
          if (aligned && !_wasAligned) {
            HapticFeedback.mediumImpact();
          }
          _wasAligned = aligned;

          if (mounted) {
            setState(() {
              _headingDeg = smoothed;
              _accuracy = reading.accuracy;
              _fieldStrengthUt = reading.fieldStrengthUt;
              _tiltDeg = reading.tiltDeg;
              _isFused = reading.fused;
              _hasSensor = true;
            });
          }
        },
        onError: (_) {
          if (mounted) setState(() => _hasSensor = false);
        },
      );
    } catch (_) {
      _hasSensor = false;
    }
  }

  double _angularDiff(double a, double b) => (b - a + 540.0) % 360.0 - 180.0;

  @override
  void dispose() {
    _compassSub?.cancel();
    _mapController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  bool get _hasMagneticInterference =>
      _headingDeg != null &&
      (_fieldStrengthUt < 18.0 || _fieldStrengthUt > 75.0 || _accuracy <= 1);

  bool get _isTooTilted => _headingDeg != null && _tiltDeg > 35.0;

  String _formatBearing(double deg, bool isAr) {
    final formatted = deg.toStringAsFixed(1);
    return isAr ? '${ArabicUtils.formatDigits(formatted, arabic: true)}°' : '$formatted°';
  }

  String _accuracyLabel(bool isAr) {
    if (_viewMode == _QiblaViewMode.satelliteLine) {
      return isAr ? 'دقة فلكية WGS-84 • بلا تداخل مغناطيسي' : 'WGS-84 Exact • Zero Magnetic Drift';
    }
    if (!_hasSensor || _headingDeg == null) {
      return isAr ? 'جاري المعايرة…' : 'Calibrating…';
    }
    if (_hasMagneticInterference) {
      return isAr ? 'تحذير: تشويش مغناطيسي' : 'Magnetic Interference';
    }
    if (_isTooTilted) {
      return isAr ? 'ضع الهاتف أفقياً' : 'Hold Phone Flat';
    }
    switch (_accuracy) {
      case 3:
        return isAr
            ? (_isFused ? 'دقة عالية • الشمال الحقيقي' : 'دقة عالية')
            : (_isFused ? 'High • True North' : 'High Accuracy');
      case 2:
        return isAr ? 'دقة جيدة' : 'Medium Accuracy';
      default:
        return isAr ? 'تحتاج معايرة ∞' : 'Calibrate (Figure-8)';
    }
  }

  Color _accuracyColor() {
    if (_viewMode == _QiblaViewMode.satelliteLine) {
      return const Color(0xFF7BE0A2);
    }
    if (!_hasSensor || _headingDeg == null) return AppColors.sandWarmGold;
    if (_hasMagneticInterference || _accuracy <= 1) {
      return const Color(0xFFFF8A65);
    }
    if (_isTooTilted) return const Color(0xFFFFC16B);
    if (_accuracy >= 3) return const Color(0xFF7BE0A2);
    if (_accuracy == 2) return AppColors.goldLight;
    return const Color(0xFFFFB56B);
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.isArabic;
    final heading = _headingDeg ?? 0.0;
    final absDelta = _angularDiff(heading, widget.qiblaBearingDeg).abs();
    final isAligned = _headingDeg != null && absDelta <= 2.0;
    final relativeQiblaDeg = widget.qiblaBearingDeg - _unwrappedHeading;

    final rayPoints = _prayerService
        .qiblaGeodesicRay(widget.latitude, widget.longitude, lengthMeters: 260, steps: 8)
        .map((p) => LatLng(p.lat, p.lng))
        .toList();

    return SakinaCard(
      gradient: AppColors.heroGradient,
      showArabesque: true,
      borderRadius: 26,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr ? 'اتجاه القبلة' : 'Qibla Compass',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.pureWhite,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _accuracyColor(),
                          ),
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            _accuracyLabel(isAr),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: _accuracyColor(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: isAligned && _viewMode == _QiblaViewMode.compass
                      ? AppColors.goldLight
                      : AppColors.mutedChampagneGold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  isAligned && _viewMode == _QiblaViewMode.compass
                      ? (isAr ? '✓ باتجاه القبلة' : '✓ Aligned')
                      : _formatBearing(widget.qiblaBearingDeg, isAr),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: isAligned && _viewMode == _QiblaViewMode.compass
                        ? AppColors.deepForestOlive
                        : AppColors.goldLight,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 2-Mode Switcher: Compass <-> Satellite Qibla Line
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.24),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.sandWarmGold.withValues(alpha: 0.28),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _QiblaTabPill(
                    icon: Icons.explore_rounded,
                    label: isAr ? 'البوصلة' : 'Compass',
                    selected: _viewMode == _QiblaViewMode.compass,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _viewMode = _QiblaViewMode.compass);
                    },
                  ),
                ),
                Expanded(
                  child: _QiblaTabPill(
                    icon: Icons.satellite_alt_rounded,
                    label: isAr ? 'خط القبلة على الخريطة' : 'Satellite Qibla Line',
                    selected: _viewMode == _QiblaViewMode.satelliteLine,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _viewMode = _QiblaViewMode.satelliteLine);
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          if (_viewMode == _QiblaViewMode.compass)
            AnimatedBuilder(
              animation: _pulseController,
              builder: (context, _) {
                final glow =
                    isAligned ? 0.30 + _pulseController.value * 0.34 : 0.08;
                return Container(
                  width: 226,
                  height: 226,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: (isAligned
                                ? const Color(0xFF7BE0A2)
                                : AppColors.goldLight)
                            .withValues(alpha: glow),
                        blurRadius: isAligned ? 34 : 16,
                        spreadRadius: isAligned ? 6 : 1,
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Fixed top reference pointer tick (phone direction)
                      Positioned(
                        top: 0,
                        child: Container(
                          width: 3,
                          height: 14,
                          decoration: BoxDecoration(
                            color: isAligned
                                ? const Color(0xFF7BE0A2)
                                : AppColors.goldLight,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                      Transform.rotate(
                        angle: -_unwrappedHeading * math.pi / 180.0,
                        child: CustomPaint(
                          size: const Size(220, 220),
                          painter: _CompassDialPainter(isArabic: isAr),
                        ),
                      ),
                      Transform.rotate(
                        angle: relativeQiblaDeg * math.pi / 180.0,
                        child: CustomPaint(
                          size: const Size(182, 182),
                          painter: _KaabaNeedlePainter(isAligned: isAligned),
                        ),
                      ),
                      Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.goldLight,
                          border: Border.all(
                            color: AppColors.deepForestOliveDark,
                            width: 2.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            )
          else
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: SizedBox(
                height: 236,
                width: double.infinity,
                child: Stack(
                  children: [
                    FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: LatLng(widget.latitude, widget.longitude),
                        initialZoom: 18.2,
                        minZoom: 5,
                        maxZoom: 19.5,
                        onMapReady: () {
                          if (mounted) setState(() => _mapReady = true);
                        },
                      ),
                      children: [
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
                        PolylineLayer(
                          polylines: [
                            // Outer glow
                            Polyline(
                              points: rayPoints,
                              color: AppColors.goldLight.withValues(alpha: 0.45),
                              strokeWidth: 7.5,
                            ),
                            // Crisp center geodesic line
                            Polyline(
                              points: rayPoints,
                              color: const Color(0xFFFFE082),
                              strokeWidth: 3.0,
                            ),
                          ],
                        ),
                        MarkerLayer(
                          markers: [
                            // User GPS dot
                            Marker(
                              point: LatLng(widget.latitude, widget.longitude),
                              width: 26,
                              height: 26,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2563EB)
                                      .withValues(alpha: 0.28),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF2563EB),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            // Kaaba badge at the end of the ray
                            Marker(
                              point: rayPoints.last,
                              width: 34,
                              height: 34,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFF141815),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: AppColors.goldLight,
                                    width: 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.goldLight
                                          .withValues(alpha: 0.55),
                                      blurRadius: 10,
                                    ),
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.mosque_rounded,
                                  size: 18,
                                  color: AppColors.goldLight,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    PositionedDirectional(
                      bottom: 8,
                      start: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          isAr
                              ? 'الخط الذهبي = اتجاه الكعبة بدقة WGS-84'
                              : 'Gold line = Exact WGS-84 Kaaba bearing',
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.goldLight,
                          ),
                        ),
                      ),
                    ),
                    PositionedDirectional(
                      top: 8,
                      end: 8,
                      child: Material(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(10),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () {
                            if (_mapReady) {
                              _mapController.move(
                                LatLng(widget.latitude, widget.longitude),
                                18.2,
                              );
                            }
                          },
                          child: const Padding(
                            padding: EdgeInsets.all(6),
                            child: Icon(
                              Icons.my_location_rounded,
                              color: AppColors.goldLight,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _MetricColumn(
                label: isAr ? 'اتجاه الهاتف' : 'Heading',
                value: _headingDeg == null
                    ? '—'
                    : _formatBearing(heading, isAr),
              ),
              Container(
                width: 1,
                height: 28,
                color: Colors.white.withValues(alpha: 0.16),
              ),
              _MetricColumn(
                label: isAr ? 'زاوية القبلة' : 'Qibla',
                value: _formatBearing(widget.qiblaBearingDeg, isAr),
              ),
              Container(
                width: 1,
                height: 28,
                color: Colors.white.withValues(alpha: 0.16),
              ),
              _MetricColumn(
                label: isAr ? 'المسافة' : 'Distance',
                value: isAr
                    ? '${ArabicUtils.formatInt(widget.distanceKm.round())} كم'
                    : '${widget.distanceKm.round()} km',
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_needsPermissionGesture && _viewMode == _QiblaViewMode.compass) ...[
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.goldLight,
                foregroundColor: AppColors.deepForestOliveDark,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _enableIosCompass,
              icon: const Icon(Icons.explore_rounded, size: 18),
              label: Text(
                isAr ? 'تفعيل بوصلة الآيفون' : 'Enable iPhone Compass',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 8),
          ],
          Text(
            _viewMode == _QiblaViewMode.satelliteLine
                ? (isAr
                    ? 'قارن الخط الذهبي بالمباني والطرق حولك لتأكيد اتجاه القبلة دون أي خطأ مغناطيسي.'
                    : 'Compare the gold geodesic line with surrounding streets and buildings for zero magnetic drift.')
                : !_hasSensor || _headingDeg == null
                    ? (isAr
                        ? 'ضع الهاتف بشكل أفقي أو حرّكه بشكل رقم 8 لمعايرة البوصلة'
                        : 'Hold phone flat or move in a figure-8 to calibrate')
                    : _hasMagneticInterference
                        ? (isAr
                            ? 'يوجد تشويش مغناطيسي قريب (معدن أو مغناطيس) — ابتعد أو استخدم «خط القبلة على الخريطة».'
                            : 'Magnetic interference detected — move away from metal or use Satellite Qibla Line.')
                        : _isTooTilted
                            ? (isAr
                                ? 'ضع الهاتف بشكل أفقي ومستوٍ للحصول على أدق قراءة ممكنة.'
                                : 'Hold your phone flat and level for maximum accuracy.')
                            : isAligned
                                ? (isAr
                                    ? 'أنت الآن متجه نحو الكعبة المشرفة مباشرة (±٢°)'
                                    : 'Facing the Holy Kaaba directly (±2°)')
                                : (isAr
                                    ? 'أدر الهاتف أفقياً حتى تنطبق الكعبة مع المؤشر العلوي'
                                    : 'Rotate flat until the Kaaba aligns with the top tick'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              color: (_hasMagneticInterference &&
                      _viewMode == _QiblaViewMode.compass)
                  ? const Color(0xFFFFAB91)
                  : AppColors.whiteMuted.withValues(alpha: 0.80),
            ),
          ),
        ],
      ),
    );
  }
}

class _QiblaTabPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _QiblaTabPill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.goldLight : Colors.transparent,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: selected
                    ? AppColors.deepForestOliveDark
                    : AppColors.whiteMuted,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: selected
                        ? AppColors.deepForestOliveDark
                        : AppColors.whiteMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricColumn extends StatelessWidget {
  final String label;
  final String value;

  const _MetricColumn({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: AppColors.whiteMuted.withValues(alpha: 0.72),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppColors.goldLight,
          ),
        ),
      ],
    );
  }
}

class _CompassDialPainter extends CustomPainter {
  final bool isArabic;

  const _CompassDialPainter({required this.isArabic});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;

    canvas.drawCircle(
      center,
      r - 4,
      Paint()..color = AppColors.deepForestOliveDark.withValues(alpha: 0.76),
    );
    canvas.drawCircle(
      center,
      r - 4,
      Paint()
        ..color = AppColors.sandWarmGold.withValues(alpha: 0.58)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.drawCircle(
      center,
      r - 22,
      Paint()
        ..color = AppColors.sandWarmGold.withValues(alpha: 0.24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );

    for (int i = 0; i < 36; i++) {
      final a = (i * 10 - 90) * math.pi / 180.0;
      final isMajor = i % 9 == 0;
      final isMid = i % 3 == 0;
      final inner = r - (isMajor ? 18 : isMid ? 14 : 10);
      final p1 = Offset(
        center.dx + math.cos(a) * (r - 5),
        center.dy + math.sin(a) * (r - 5),
      );
      final p2 = Offset(
        center.dx + math.cos(a) * inner,
        center.dy + math.sin(a) * inner,
      );
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = isMajor
              ? AppColors.goldLight
              : Colors.white.withValues(alpha: 0.35)
          ..strokeWidth = isMajor ? 2.2 : 1.0,
      );
    }

    final labels = isArabic ? ['ش', 'ق', 'ج', 'غ'] : ['N', 'E', 'S', 'W'];
    for (int i = 0; i < 4; i++) {
      final a = (i * 90 - 90) * math.pi / 180.0;
      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
            fontFamily: isArabic ? 'Tajawal' : 'Inter',
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: i == 0 ? AppColors.goldLight : AppColors.warmOffWhite,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final pos = Offset(
        center.dx + math.cos(a) * (r - 34) - tp.width / 2,
        center.dy + math.sin(a) * (r - 34) - tp.height / 2,
      );
      tp.paint(canvas, pos);
    }
  }

  @override
  bool shouldRepaint(covariant _CompassDialPainter oldDelegate) =>
      oldDelegate.isArabic != isArabic;
}

class _KaabaNeedlePainter extends CustomPainter {
  final bool isAligned;

  const _KaabaNeedlePainter({required this.isAligned});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    final needle = Path()
      ..moveTo(cx, 18)
      ..lineTo(cx - 8, cy)
      ..lineTo(cx, cy + 40)
      ..lineTo(cx + 8, cy)
      ..close();

    canvas.drawPath(
      needle,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            isAligned ? const Color(0xFF7BE0A2) : AppColors.goldLight,
            AppColors.sandWarmGold,
            Colors.white.withValues(alpha: 0.25),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    final kRect = Rect.fromCenter(center: Offset(cx, 20), width: 20, height: 20);
    final kRRect = RRect.fromRectAndRadius(kRect, const Radius.circular(3));
    canvas.drawRRect(kRRect, Paint()..color = const Color(0xFF141815));
    canvas.drawRRect(
      kRRect,
      Paint()
        ..color = isAligned ? const Color(0xFF7BE0A2) : AppColors.goldLight
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawLine(
      Offset(kRect.left + 1, kRect.top + 6),
      Offset(kRect.right - 1, kRect.top + 6),
      Paint()
        ..color = AppColors.goldLight
        ..strokeWidth = 2.2,
    );
  }

  @override
  bool shouldRepaint(covariant _KaabaNeedlePainter oldDelegate) =>
      oldDelegate.isAligned != isAligned;
}
