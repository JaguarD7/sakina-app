import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../data/models/athkar_models.dart';
import '../../providers/athkar_provider.dart';
import '../../providers/settings_provider.dart';

class _BeadStyle {
  final String id;
  final String nameAr;
  final String nameEn;
  final Color highlight;
  final Color mid;
  final Color deep;
  final Color spacer;
  final Color spacerDeep;
  final Color cord;

  const _BeadStyle({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.highlight,
    required this.mid,
    required this.deep,
    required this.spacer,
    required this.spacerDeep,
    required this.cord,
  });

  static const List<_BeadStyle> all = [
    _BeadStyle(
      id: 'emerald',
      nameAr: 'زمرد',
      nameEn: 'Emerald',
      highlight: Color(0xFF66C790),
      mid: Color(0xFF1F4B32),
      deep: Color(0xFF0C2115),
      spacer: Color(0xFFE6C868),
      spacerDeep: Color(0xFF8C6923),
      cord: Color(0xFFC5A059),
    ),
    _BeadStyle(
      id: 'gold',
      nameAr: 'ذهب',
      nameEn: 'Gold',
      highlight: Color(0xFFFFF2C2),
      mid: Color(0xFFD4AF37),
      deep: Color(0xFF755712),
      spacer: Color(0xFF284833),
      spacerDeep: Color(0xFF112117),
      cord: Color(0xFF466A53),
    ),
    _BeadStyle(
      id: 'pearl',
      nameAr: 'لؤلؤ',
      nameEn: 'Pearl',
      highlight: Color(0xFFFFFFFF),
      mid: Color(0xFFEAE3D2),
      deep: Color(0xFFABA18E),
      spacer: Color(0xFFD4AF37),
      spacerDeep: Color(0xFF8C6923),
      cord: Color(0xFFC5A059),
    ),
  ];
}

/// Calm, spacious, arc-length-spaced interactive Tasbih harmonized with Sakina's
/// Light and Dark emerald/champagne-gold palette.
class TasbihScreen extends StatefulWidget {
  const TasbihScreen({super.key});

  @override
  State<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<TasbihScreen>
    with TickerProviderStateMixin {
  late final AnimationController _slideController;
  late final AnimationController _settleController;
  late final AnimationController _rippleController;
  late final AnimationController _celebrationController;

  int _styleIndex = 0;
  double _dragDistance = 0.0;
  bool _dragTriggered = false;

  _BeadStyle get _style => _BeadStyle.all[_styleIndex];

  @override
  void initState() {
    super.initState();
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _settleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _celebrationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _slideController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        _settleController.forward(from: 0);
      }
    });
  }

  @override
  void dispose() {
    _slideController.dispose();
    _settleController.dispose();
    _rippleController.dispose();
    _celebrationController.dispose();
    super.dispose();
  }

  Future<void> _advanceOneBead(
    AthkarProvider athkar,
    SettingsProvider settings,
  ) async {
    if (settings.tasbihHapticsEnabled) {
      HapticFeedback.lightImpact();
    }
    if (settings.tasbihSoundEnabled) {
      SystemSound.play(SystemSoundType.click);
    }
    _slideController.forward(from: 0);
    _rippleController.forward(from: 0);

    final hitTarget = await athkar.incrementTasbih();
    if (hitTarget) {
      if (settings.tasbihHapticsEnabled) {
        HapticFeedback.heavyImpact();
      }
      _celebrationController.forward(from: 0);
    }
  }

  void _onPanUpdate(
    DragUpdateDetails details,
    AthkarProvider athkar,
    SettingsProvider settings,
  ) {
    final dy = details.delta.dy;
    if (dy <= 0 && _dragDistance == 0) return;
    setState(() {
      _dragDistance = (_dragDistance + dy).clamp(0.0, 96.0);
    });
    if (!_dragTriggered && _dragDistance >= 48.0) {
      _dragTriggered = true;
      _advanceOneBead(athkar, settings);
      setState(() => _dragDistance = 0.0);
    }
  }

  void _onPanEnd(DragEndDetails details) {
    _dragTriggered = false;
    if (_dragDistance > 0) {
      setState(() => _dragDistance = 0.0);
    }
  }

  void _cycleBeadStyle() {
    HapticFeedback.selectionClick();
    setState(() {
      _styleIndex = (_styleIndex + 1) % _BeadStyle.all.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final athkar = context.watch<AthkarProvider>();
    final isAr = settings.isArabic;
    final isDark = settings.isDarkMode;
    final preset = athkar.activePreset;
    final count = athkar.tasbihCount;
    final target = athkar.tasbihTarget;
    final style = _style;

    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final textColor = isDark ? AppColors.nightText : AppColors.darkCharcoal;
    final mutedColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;
    final cardBg = isDark ? AppColors.nightCard : AppColors.softCardElevated;
    final accentGold = isDark ? AppColors.goldLight : AppColors.sandWarmGold;

    final roundNumber = target > 0
        ? ((count ~/ target) + (count > 0 && count % target == 0 ? 0 : 1))
        : 1;
    final inRoundCount = target > 0
        ? (count > 0 && count % target == 0 ? target : count % target)
        : count;
    final ringProgress = target > 0
        ? (inRoundCount / target).clamp(0.0, 1.0)
        : ((count % 33) / 33.0);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [AppColors.nightBg, AppColors.nightSurface]
                : const [AppColors.warmOffWhite, AppColors.softCardTint],
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: ArabesquePatternPainter(
                  color: isDark
                      ? const Color(0x0AD4AF37)
                      : const Color(0x0EC5A059),
                  cellSize: 64,
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  // Minimal Top Bar
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: Icon(
                            Icons.arrow_back_ios_new_rounded,
                            color: titleColor,
                            size: 20,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            isAr ? 'التسبيح' : 'Tasbih',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 25,
                              fontWeight: FontWeight.w700,
                              color: titleColor,
                            ),
                          ),
                        ),
                        // Bead style cycle dot button
                        IconButton(
                          tooltip: isAr
                              ? 'تغيير اللون: ${style.nameAr}'
                              : 'Bead color: ${style.nameEn}',
                          onPressed: _cycleBeadStyle,
                          icon: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                center: const Alignment(-0.35, -0.35),
                                colors: [
                                  style.highlight,
                                  style.mid,
                                  style.deep,
                                ],
                              ),
                              border: Border.all(
                                color: accentGold,
                                width: 1.4,
                              ),
                            ),
                          ),
                        ),
                        DarkModeToggleButton(
                          isDark: isDark,
                          tooltip: isAr ? 'الوضع الليلي' : 'Dark Mode',
                          onToggle: settings.toggleDarkMode,
                        ),
                        IconButton(
                          tooltip: isAr ? 'صوت النقر' : 'Click sound',
                          onPressed: () => settings
                              .setTasbihSound(!settings.tasbihSoundEnabled),
                          icon: Icon(
                            settings.tasbihSoundEnabled
                                ? Icons.volume_up_rounded
                                : Icons.volume_off_rounded,
                            color: titleColor,
                            size: 21,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Compact Preset Selector Chips
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: TasbihPreset.presets.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final p = TasbihPreset.presets[index];
                        final selected = p.id == preset.id;
                        return ChoiceChip(
                          visualDensity: VisualDensity.compact,
                          showCheckmark: false,
                          label: Text(
                            isAr ? p.phraseAr : p.phraseEn,
                            style: TextStyle(
                              fontSize: 11.8,
                              fontWeight:
                                  selected ? FontWeight.w800 : FontWeight.w600,
                              color: selected
                                  ? (isDark
                                      ? AppColors.deepForestOliveDark
                                      : AppColors.goldLight)
                                  : textColor,
                            ),
                          ),
                          selected: selected,
                          selectedColor: isDark
                              ? AppColors.goldLight
                              : AppColors.deepForestOlive,
                          backgroundColor: cardBg,
                          side: BorderSide(
                            color: selected
                                ? accentGold
                                : AppColors.goldHairline,
                            width: 0.85,
                          ),
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            athkar.setTasbihPreset(p);
                          },
                        );
                      },
                    ),
                  ),

                  // Open Clean Dhikr Phrase (no heavy box stealing vertical space)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 14, 24, 4),
                    child: Column(
                      children: [
                        Text(
                          preset.phraseAr,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 27,
                            fontWeight: FontWeight.w700,
                            color: titleColor,
                            height: 1.38,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          preset.reference,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.2,
                            color: mutedColor,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Spacious Full-Height Interactive Strand + Side Counter
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _advanceOneBead(athkar, settings),
                      onVerticalDragUpdate: (d) =>
                          _onPanUpdate(d, athkar, settings),
                      onVerticalDragEnd: _onPanEnd,
                      onVerticalDragCancel: () {
                        _dragTriggered = false;
                        setState(() => _dragDistance = 0.0);
                      },
                      child: Stack(
                        children: [
                          // Smooth arc-length-spaced bead strand
                          Positioned.fill(
                            child: AnimatedBuilder(
                              animation: Listenable.merge([
                                _slideController,
                                _settleController,
                                _rippleController,
                                _celebrationController,
                              ]),
                              builder: (context, _) {
                                final slideAnim = Curves.easeOutQuart
                                    .transform(_slideController.value);
                                final dragProgress =
                                    (_dragDistance / 60.0).clamp(0.0, 1.0);
                                final settle = math.sin(
                                      _settleController.value * math.pi,
                                    ) *
                                    (1.0 - _settleController.value);
                                return CustomPaint(
                                  painter: _TasbihArcPainter(
                                    style: style,
                                    isDark: isDark,
                                    isRtl: isAr,
                                    count: count,
                                    slideProgress: _slideController.isAnimating
                                        ? slideAnim
                                        : dragProgress,
                                    settleBounce: settle,
                                    ripple: _rippleController.value,
                                    celebration: _celebrationController.value,
                                  ),
                                );
                              },
                            ),
                          ),

                          // Floating Counter in the open opposite side (zero overlap!)
                          Align(
                            alignment: isAr
                                ? const Alignment(0.46, -0.02)
                                : const Alignment(-0.46, -0.02),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 132,
                                  height: 132,
                                  child: CustomPaint(
                                    painter: _CounterRingPainter(
                                      progress: ringProgress,
                                      trackColor: isDark
                                          ? Colors.white.withValues(alpha: 0.12)
                                          : AppColors.softSand,
                                      progressColor: accentGold,
                                    ),
                                    child: Center(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            ArabicUtils.formatInt(
                                              count,
                                              arabic: isAr,
                                            ),
                                            style: TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 44,
                                              fontWeight: FontWeight.w800,
                                              color: titleColor,
                                              height: 1.0,
                                            ),
                                          ),
                                          if (target > 0) ...[
                                            const SizedBox(height: 5),
                                            Text(
                                              isAr
                                                  ? 'من ${ArabicUtils.formatInt(target)}'
                                                  : 'of $target',
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w700,
                                                color: accentGold,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                if (target > 0) ...[
                                  const SizedBox(height: 12),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 11,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.softGoldTint,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: AppColors.goldHairline,
                                        width: 0.8,
                                      ),
                                    ),
                                    child: Text(
                                      isAr
                                          ? 'الدورة ${ArabicUtils.formatInt(roundNumber)}'
                                          : 'Round $roundNumber',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: titleColor,
                                      ),
                                    ),
                                  ),
                                ],
                                // Subtle hint shown only before the first tap
                                if (count == 0) ...[
                                  const SizedBox(height: 18),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.swipe_down_rounded,
                                        size: 15,
                                        color: accentGold,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        isAr
                                            ? 'اضغط أو اسحب للتسبيح'
                                            : 'Tap or swipe to count',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: mutedColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Slim Single-Row Bottom Control Bar
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.goldHairline,
                        width: 0.85,
                      ),
                    ),
                    child: Row(
                      children: [
                        ...([33, 99, 100, 0].map((t) {
                          final selected = target == t;
                          return Padding(
                            padding: const EdgeInsetsDirectional.only(end: 5),
                            child: ChoiceChip(
                              visualDensity: VisualDensity.compact,
                              showCheckmark: false,
                              labelPadding:
                                  const EdgeInsets.symmetric(horizontal: 5),
                              label: Text(
                                t == 0
                                    ? '∞'
                                    : ArabicUtils.formatInt(t, arabic: isAr),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: selected
                                      ? (isDark
                                          ? AppColors.deepForestOliveDark
                                          : AppColors.goldLight)
                                      : textColor,
                                ),
                              ),
                              selected: selected,
                              selectedColor: isDark
                                  ? AppColors.goldLight
                                  : AppColors.deepForestOlive,
                              backgroundColor: isDark
                                  ? AppColors.nightSurface
                                  : AppColors.softCardTint,
                              side: const BorderSide(
                                color: AppColors.goldHairline,
                                width: 0.65,
                              ),
                              onSelected: (_) {
                                HapticFeedback.selectionClick();
                                athkar.setTasbihTarget(t);
                              },
                            ),
                          );
                        })),
                        const Spacer(),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              isAr ? 'اليوم' : 'Today',
                              style: TextStyle(fontSize: 9.5, color: mutedColor),
                            ),
                            Text(
                              ArabicUtils.formatInt(
                                athkar.tasbihTotalToday,
                                arabic: isAr,
                              ),
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: titleColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          tooltip: isAr ? 'تصفير' : 'Reset',
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            HapticFeedback.mediumImpact();
                            athkar.resetTasbih();
                          },
                          icon: Icon(
                            Icons.refresh_rounded,
                            color: accentGold,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CounterRingPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color progressColor;

  const _CounterRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 6;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5,
    );

    final sweep = 2 * math.pi * progress.clamp(0.0, 1.0);
    if (sweep > 0.01) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..color = progressColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.0
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CounterRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.progressColor != progressColor;
}

/// Smooth arc-length parameterized Misbaha painter guaranteeing exact pixel
/// spacing between beads so they NEVER overlap or squish at any screen size.
class _TasbihArcPainter extends CustomPainter {
  final _BeadStyle style;
  final bool isDark;
  final bool isRtl;
  final int count;
  final double slideProgress;
  final double settleBounce;
  final double ripple;
  final double celebration;

  const _TasbihArcPainter({
    required this.style,
    required this.isDark,
    required this.isRtl,
    required this.count,
    required this.slideProgress,
    required this.settleBounce,
    required this.ripple,
    required this.celebration,
  });

  List<({Offset pt, double dist})> _buildArcTable(Size size) {
    // Graceful vertical arc placed cleanly along one side so the counter sits in open space
    final baseX = isRtl ? size.width * 0.25 : size.width * 0.75;
    final curveBow = isRtl ? size.width * 0.09 : -size.width * 0.09;

    final p0 = Offset(baseX + curveBow * 0.4, 8);
    final p1 = Offset(baseX - curveBow, size.height * 0.34);
    final p2 = Offset(baseX + curveBow * 0.85, size.height * 0.68);
    final p3 = Offset(baseX - curveBow * 0.25, size.height - 46);

    const steps = 120;
    final table = <({Offset pt, double dist})>[];
    double acc = 0;
    Offset? prev;
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final u = 1.0 - t;
      final pt = p0 * (u * u * u) +
          p1 * (3 * u * u * t) +
          p2 * (3 * u * t * t) +
          p3 * (t * t * t);
      if (prev != null) {
        acc += (pt - prev).distance;
      }
      table.add((pt: pt, dist: acc));
      prev = pt;
    }
    return table;
  }

  ({Offset pt, double angle}) _sampleAtDist(
    List<({Offset pt, double dist})> table,
    double targetDist,
  ) {
    final total = table.last.dist;
    final clamped = targetDist.clamp(0.0, total);
    var idx = 0;
    while (idx < table.length - 2 && table[idx + 1].dist < clamped) {
      idx++;
    }
    final a = table[idx];
    final b = table[idx + 1];
    final span = (b.dist - a.dist);
    final f = span > 0.0001 ? (clamped - a.dist) / span : 0.0;
    final pt = Offset.lerp(a.pt, b.pt, f)!;
    final angle = math.atan2(b.pt.dy - a.pt.dy, b.pt.dx - a.pt.dx);
    return (pt: pt, angle: angle);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.height < 120) return;

    final table = _buildArcTable(size);
    final totalLen = table.last.dist;

    // Guaranteed non-overlapping bead radius sized from vertical arc length
    final beadR = (size.height * 0.056).clamp(16.0, 24.0);
    final pitch = beadR * 2.48; // Always >= 2.48R center-to-center => crisp breathing room!
    final centerDist = totalLen * 0.50;

    // Exact pixel positions for 3 upper waiting beads + generous center gap + 3 lower counted beads
    final gapHalf = beadR * 1.95;
    final upperDists = [
      centerDist - gapHalf - pitch * 2,
      centerDist - gapHalf - pitch,
      centerDist - gapHalf,
    ];
    final lowerDists = [
      centerDist + gapHalf,
      centerDist + gapHalf + pitch,
      centerDist + gapHalf + pitch * 2,
    ];
    final slideSpan = gapHalf * 2; // Exact distance leading bead crosses from upper to lower!

    final gapSample = _sampleAtDist(table, centerDist);

    // Subtle champagne-gold ripple at the open sliding gap
    if (ripple > 0.01 && ripple < 0.99) {
      canvas.drawCircle(
        gapSample.pt,
        beadR * 0.9 + ripple * beadR * 2.1,
        Paint()
          ..color = (isDark ? AppColors.goldLight : AppColors.sandWarmGold)
              .withValues(alpha: (1.0 - ripple) * 0.42)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }

    // Round-completion champagne-gold burst
    if (celebration > 0.01 && celebration < 0.99) {
      final burstR = beadR + celebration * beadR * 4.2;
      final fade = (1.0 - celebration).clamp(0.0, 1.0);
      final col = isDark ? AppColors.goldLight : AppColors.mutedChampagneGold;
      canvas.drawCircle(
        gapSample.pt,
        burstR,
        Paint()
          ..color = col.withValues(alpha: fade * 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
      for (var i = 0; i < 10; i++) {
        final a = (i / 10.0) * 2 * math.pi + celebration * 0.4;
        final pos = Offset(
          gapSample.pt.dx + math.cos(a) * burstR,
          gapSample.pt.dy + math.sin(a) * burstR,
        );
        canvas.drawCircle(
          pos,
          3.4 * fade + 1.0,
          Paint()..color = col.withValues(alpha: fade * 0.9),
        );
      }
    }

    // Draw braided silk cord
    final cordPath = Path();
    for (var i = 0; i < table.length; i++) {
      final pt = table[i].pt;
      if (i == 0) {
        cordPath.moveTo(pt.dx, pt.dy);
      } else {
        cordPath.lineTo(pt.dx, pt.dy);
      }
    }
    canvas.drawPath(
      cordPath.shift(const Offset(2.5, 4)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.0
        ..strokeCap = StrokeCap.round
        ..color = Colors.black.withValues(alpha: isDark ? 0.32 : 0.14),
    );
    canvas.drawPath(
      cordPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.6
        ..strokeCap = StrokeCap.round
        ..color = style.cord,
    );

    // Tassel cleanly below last bead
    final endSample = _sampleAtDist(table, totalLen);
    _drawTassel(canvas, endSample.pt);

    // Upper waiting beads (leading bead slides across exact gapSpan; trailing ones advance 1 pitch)
    for (var i = 0; i < upperDists.length; i++) {
      final isLeading = i == upperDists.length - 1;
      final d = upperDists[i] + slideProgress * (isLeading ? slideSpan : pitch);
      if (d < beadR * 0.6) continue;
      final s = _sampleAtDist(table, d);
      final beadNumber = count + (upperDists.length - i);
      final isSpacer = beadNumber > 0 && beadNumber % 11 == 0;
      if (isSpacer) {
        _drawSpacerBead(canvas, s.pt, beadR * 0.68, s.angle);
      } else {
        _drawGlossyBead(canvas, s.pt, beadR, s.angle, active: isLeading);
      }
    }

    // Lower counted beads (glide down 1 pitch smoothly; top bead gently settles on collision)
    for (var i = 0; i < lowerDists.length; i++) {
      final beadNumber = count - i;
      if (beadNumber <= 0 && i > 1) continue;
      final settleOffset = i == 0 ? settleBounce * 4.5 : settleBounce * 2.0;
      final d = lowerDists[i] + slideProgress * pitch + settleOffset;
      if (d > totalLen - beadR * 1.1) continue;
      final s = _sampleAtDist(table, d);
      final isSpacer = beadNumber > 0 && beadNumber % 11 == 0;
      if (isSpacer) {
        _drawSpacerBead(canvas, s.pt, beadR * 0.68, s.angle);
      } else {
        _drawGlossyBead(canvas, s.pt, beadR, s.angle, active: false);
      }
    }
  }

  void _drawGlossyBead(
    Canvas canvas,
    Offset center,
    double radius,
    double tangentAngle, {
    required bool active,
  }) {
    // Soft ground shadow
    canvas.drawCircle(
      center.translate(3.5, 6.5),
      radius * 0.94,
      Paint()
        ..color = Colors.black.withValues(alpha: isDark ? 0.42 : 0.20)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.5),
    );

    // Metallic collar caps along cord axis
    final collarDist = radius * 0.88;
    for (final sign in const [-1.0, 1.0]) {
      final capPos = Offset(
        center.dx + math.cos(tangentAngle) * collarDist * sign,
        center.dy + math.sin(tangentAngle) * collarDist * sign,
      );
      canvas.save();
      canvas.translate(capPos.dx, capPos.dy);
      canvas.rotate(tangentAngle + math.pi / 2);
      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: radius * 0.54,
        height: radius * 0.20,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(4)),
        Paint()
          ..shader = LinearGradient(
            colors: [
              style.spacerDeep,
              style.spacer,
              Colors.white.withValues(alpha: 0.85),
              style.spacer,
              style.spacerDeep,
            ],
          ).createShader(rect),
      );
      canvas.restore();
    }

    // Leading bead soft glow
    if (active) {
      canvas.drawCircle(
        center,
        radius * 1.18,
        Paint()
          ..color = (isDark ? AppColors.goldLight : AppColors.sandWarmGold)
              .withValues(alpha: 0.22)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }

    // 3D sphere shading
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.34, -0.36),
          radius: 0.96,
          colors: [style.highlight, style.mid, style.deep],
          stops: const [0.0, 0.44, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );

    // Crisp specular reflection
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(-radius * 0.30, -radius * 0.34),
        width: radius * 0.46,
        height: radius * 0.26,
      ),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.65)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.1),
    );
  }

  void _drawSpacerBead(
    Canvas canvas,
    Offset center,
    double radius,
    double tangentAngle,
  ) {
    canvas.drawCircle(
      center.translate(2.5, 5),
      radius,
      Paint()
        ..color = Colors.black.withValues(alpha: isDark ? 0.38 : 0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(tangentAngle + math.pi / 2);
    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: radius * 2.0,
      height: radius * 1.1,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(radius * 0.5)),
      Paint()
        ..shader = LinearGradient(
          colors: [
            style.spacerDeep,
            style.spacer,
            Colors.white.withValues(alpha: 0.88),
            style.spacer,
            style.spacerDeep,
          ],
        ).createShader(rect),
    );
    canvas.restore();
  }

  void _drawTassel(Canvas canvas, Offset top) {
    canvas.drawCircle(top, 5.5, Paint()..color = style.spacer);
    for (var i = -4; i <= 4; i++) {
      final spread = i * 2.5;
      final end = Offset(top.dx + spread, top.dy + 28 - i.abs() * 1.2);
      canvas.drawLine(
        top,
        end,
        Paint()
          ..color = style.cord.withValues(alpha: 0.88 - i.abs() * 0.05)
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TasbihArcPainter oldDelegate) {
    return oldDelegate.style.id != style.id ||
        oldDelegate.isDark != isDark ||
        oldDelegate.isRtl != isRtl ||
        oldDelegate.count != count ||
        oldDelegate.slideProgress != slideProgress ||
        oldDelegate.settleBounce != settleBounce ||
        oldDelegate.ripple != ripple ||
        oldDelegate.celebration != celebration;
  }
}
