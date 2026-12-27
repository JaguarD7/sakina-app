import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../services/compass_bridge.dart';

/// Precision True-North Qibla compass powered by Android's hardware-fused
/// `TYPE_ROTATION_VECTOR` + `GeomagneticField` declination correction, and
/// iPhone Safari's `webkitCompassHeading` via `CompassBridge`.
class QiblaCompassWidget extends StatefulWidget {
  final double qiblaBearingDeg;
  final double distanceKm;
  final double latitude;
  final double longitude;
  final bool isArabic;

  const QiblaCompassWidget({
    super.key,
    required this.qiblaBearingDeg,
    required this.distanceKm,
    required this.latitude,
    required this.longitude,
    required this.isArabic,
  });

  @override
  State<QiblaCompassWidget> createState() => _QiblaCompassWidgetState();
}

class _QiblaCompassWidgetState extends State<QiblaCompassWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  StreamSubscription<CompassReading>? _compassSub;

  double? _headingDeg; // Normalized 0..360°
  double _unwrappedHeading = 0.0; // Continuous unwrapped angle (no 359->0 snap)
  double? _sinAvg;
  double? _cosAvg;
  int _accuracy = 3; // 3=High, 2=Medium, 1=Low, 0=Unreliable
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
    if (!_needsPermissionGesture &&
        ((oldWidget.latitude - widget.latitude).abs() > 0.2 ||
            (oldWidget.longitude - widget.longitude).abs() > 0.2)) {
      _compassSub?.cancel();
      _startCompassStream();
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
      ).listen(
        (CompassReading reading) {
          final raw = reading.heading;
          if (raw.isNaN) return;

          // Circular low-pass filter (sin/cos vector smoothing)
          final rad = raw * math.pi / 180.0;
          const alpha = 0.20;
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
          final aligned = diff <= 4.0;
          if (aligned && !_wasAligned) {
            HapticFeedback.mediumImpact();
          }
          _wasAligned = aligned;

          if (mounted) {
            setState(() {
              _headingDeg = smoothed;
              _accuracy = reading.accuracy;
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
    _pulseController.dispose();
    super.dispose();
  }

  String _accuracyLabel(bool isAr) {
    if (!_hasSensor || _headingDeg == null) {
      return isAr ? 'جاري المعايرة…' : 'Calibrating…';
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
    if (!_hasSensor || _headingDeg == null) return AppColors.sandWarmGold;
    if (_accuracy >= 3) return const Color(0xFF7BE0A2);
    if (_accuracy == 2) return AppColors.goldLight;
    return const Color(0xFFFFB56B);
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.isArabic;
    final heading = _headingDeg ?? 0.0;
    final absDelta = _angularDiff(heading, widget.qiblaBearingDeg).abs();
    final isAligned = _headingDeg != null && absDelta <= 4.0;
    final relativeQiblaDeg = widget.qiblaBearingDeg - _unwrappedHeading;

    return SakinaCard(
      gradient: AppColors.heroGradient,
      showArabesque: true,
      borderRadius: 26,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      child: Column(
        children: [
          Row(
            children: [
              Column(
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
                      Text(
                        _accuracyLabel(isAr),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _accuracyColor(),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: isAligned
                      ? AppColors.goldLight
                      : AppColors.mutedChampagneGold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  isAligned
                      ? (isAr ? '✓ باتجاه القبلة' : '✓ Aligned')
                      : (isAr
                          ? '${ArabicUtils.formatInt(widget.qiblaBearingDeg.round())}°'
                          : '${widget.qiblaBearingDeg.round()}°'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: isAligned
                        ? AppColors.deepForestOlive
                        : AppColors.goldLight,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Compass dial with alignment pulse glow
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, _) {
              final glow = isAligned ? 0.28 + _pulseController.value * 0.34 : 0.08;
              return Container(
                width: 226,
                height: 226,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.goldLight.withValues(alpha: glow),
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
          ),

          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _MetricColumn(
                label: isAr ? 'اتجاه الهاتف' : 'Heading',
                value: _headingDeg == null
                    ? '—'
                    : (isAr
                        ? '${ArabicUtils.formatInt(heading.round())}°'
                        : '${heading.round()}°'),
              ),
              Container(
                width: 1,
                height: 28,
                color: Colors.white.withValues(alpha: 0.16),
              ),
              _MetricColumn(
                label: isAr ? 'زاوية القبلة' : 'Qibla',
                value: isAr
                    ? '${ArabicUtils.formatInt(widget.qiblaBearingDeg.round())}°'
                    : '${widget.qiblaBearingDeg.round()}°',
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
          const SizedBox(height: 12),
          if (_needsPermissionGesture) ...[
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
            !_hasSensor || _headingDeg == null
                ? (isAr
                    ? 'ضع الهاتف بشكل أفقي أو حرّكه بشكل رقم 8 لمعايرة البوصلة'
                    : 'Hold phone flat or move in a figure-8 to calibrate')
                : _accuracy <= 1
                    ? (isAr
                        ? 'دقة المستشعر منخفضة — ابتعد عن المعادن وحرّك الهاتف بشكل رقم 8'
                        : 'Low accuracy — move away from metal and trace a figure-8')
                    : isAligned
                        ? (isAr
                            ? 'أنت الآن متجه نحو الكعبة المشرفة مباشرة'
                            : 'You are facing the Holy Kaaba directly')
                        : (isAr
                            ? 'أدر الهاتف أفقياً حتى تنطبق الكعبة مع المؤشر العلوي'
                            : 'Rotate flat until the Kaaba aligns with the top tick'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              color: AppColors.whiteMuted.withValues(alpha: 0.80),
            ),
          ),
        ],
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
