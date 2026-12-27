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

class _SakinaBeadStyle {
  final String id;
  final String nameAr;
  final String nameEn;
  final Color highlight;
  final Color mid;
  final Color deep;
  final Color spacer;
  final Color spacerDeep;
  final Color cord;

  const _SakinaBeadStyle({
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

  /// 3 cohesive bead styles harmonized strictly with Sakina's Emerald & Champagne Gold palette.
  static const List<_SakinaBeadStyle> all = [
    _SakinaBeadStyle(
      id: 'emerald',
      nameAr: 'زمرد سكينة',
      nameEn: 'Emerald',
      highlight: Color(0xFF66C790),
      mid: Color(0xFF1F4B32),
      deep: Color(0xFF0C2115),
      spacer: Color(0xFFE6C868),
      spacerDeep: Color(0xFF8C6923),
      cord: Color(0xFFC5A059),
    ),
    _SakinaBeadStyle(
      id: 'gold',
      nameAr: 'ذهب سكينة',
      nameEn: 'Gold',
      highlight: Color(0xFFFFF2C2),
      mid: Color(0xFFD4AF37),
      deep: Color(0xFF755712),
      spacer: Color(0xFF284833),
      spacerDeep: Color(0xFF112117),
      cord: Color(0xFF466A53),
    ),
    _SakinaBeadStyle(
      id: 'pearl',
      nameAr: 'لؤلؤ العاج',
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

/// Fathakironi-style realistic animated electronic Misbaha harmonized strictly
/// with Sakina's Light & Dark emerald/champagne-gold design language.
/// Supports both tapping and vertical/horizontal swiping along the braided cord,
/// metallic collar caps, bead-collision micro-bounce, ripple ring, and round celebration.
class TasbihScreen extends StatefulWidget {
  const TasbihScreen({super.key});

  @override
  State<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<TasbihScreen>
    with TickerProviderStateMixin {
  late final AnimationController _slideController;
  late final AnimationController _bounceController;
  late final AnimationController _rippleController;
  late final AnimationController _celebrationController;

  int _styleIndex = 0;
  double _dragDistance = 0.0;
  bool _dragTriggered = false;

  _SakinaBeadStyle get _style => _SakinaBeadStyle.all[_styleIndex];

  @override
  void initState() {
    super.initState();
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 210),
    );
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
    _celebrationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );

    _slideController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        _bounceController.forward(from: 0);
      }
    });
  }

  @override
  void dispose() {
    _slideController.dispose();
    _bounceController.dispose();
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
    // Allow natural diagonal/vertical/horizontal thumb swiping along the arched cord
    final delta = details.delta.dy * 0.85 + details.delta.dx * 0.35;
    setState(() {
      _dragDistance = (_dragDistance + delta).clamp(0.0, 90.0);
    });
    if (!_dragTriggered && _dragDistance >= 46.0) {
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
    final accentGold =
        isDark ? AppColors.goldLight : AppColors.sandWarmGold;

    final roundNumber = target > 0
        ? ((count ~/ target) + (count > 0 && count % target == 0 ? 0 : 1))
        : 1;
    final inRoundCount = target > 0
        ? (count > 0 && count % target == 0 ? target : count % target)
        : count;
    final ringProgress =
        target > 0 ? (inRoundCount / target).clamp(0.0, 1.0) : ((count % 33) / 33.0);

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
                      ? const Color(0x0CD4AF37)
                      : const Color(0x10C5A059),
                  cellSize: 60,
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  // Top Bar aligned with Sakina screens
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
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
                            isAr ? 'المسبحة الإلكترونية' : 'Electronic Misbaha',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 25,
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
                        const SizedBox(width: 4),
                        IconButton(
                          tooltip: isAr ? 'صوت النقر' : 'Click sound',
                          onPressed: () => settings
                              .setTasbihSound(!settings.tasbihSoundEnabled),
                          icon: Icon(
                            settings.tasbihSoundEnabled
                                ? Icons.volume_up_rounded
                                : Icons.volume_off_rounded,
                            color: titleColor,
                            size: 22,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Dhikr Preset Selector Chips
                  SizedBox(
                    height: 38,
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
                              fontSize: 12,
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
                            width: 0.9,
                          ),
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            athkar.setTasbihPreset(p);
                          },
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Active Dhikr & Sakina Counter Card
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.goldHairline,
                          width: 0.9,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isDark
                                ? Colors.black.withValues(alpha: 0.25)
                                : AppColors.deepForestOlive
                                    .withValues(alpha: 0.06),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Text(
                            preset.phraseAr,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 23,
                              fontWeight: FontWeight.w700,
                              color: titleColor,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            preset.reference,
                            style: TextStyle(
                              fontSize: 11,
                              color: mutedColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                ArabicUtils.formatInt(count, arabic: isAr),
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 34,
                                  fontWeight: FontWeight.w800,
                                  color: titleColor,
                                  height: 1.0,
                                ),
                              ),
                              if (target > 0) ...[
                                const SizedBox(width: 7),
                                Text(
                                  isAr
                                      ? 'من ${ArabicUtils.formatInt(target)}'
                                      : 'of $target',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: accentGold,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.softGoldTint,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: AppColors.goldHairline,
                                    ),
                                  ),
                                  child: Text(
                                    isAr
                                        ? 'الدورة ${ArabicUtils.formatInt(roundNumber)}'
                                        : 'Round $roundNumber',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: titleColor,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 4),

                  // Interactive Fathakironi-Style 3D Sliding Misbaha Area
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _advanceOneBead(athkar, settings),
                      onPanUpdate: (d) => _onPanUpdate(d, athkar, settings),
                      onPanEnd: _onPanEnd,
                      onPanCancel: () {
                        _dragTriggered = false;
                        setState(() => _dragDistance = 0.0);
                      },
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          AnimatedBuilder(
                            animation: Listenable.merge([
                              _slideController,
                              _bounceController,
                              _rippleController,
                              _celebrationController,
                            ]),
                            builder: (context, _) {
                              final slideAnim = Curves.easeOutCubic
                                  .transform(_slideController.value);
                              final dragProgress =
                                  (_dragDistance / 52.0).clamp(0.0, 1.0);
                              final bounce = math.sin(
                                    _bounceController.value * math.pi,
                                  ) *
                                  (1.0 - _bounceController.value);
                              return SizedBox.expand(
                                child: CustomPaint(
                                  painter: _MisbahaStrandPainter(
                                    style: style,
                                    isDark: isDark,
                                    count: count,
                                    slideProgress: _slideController.isAnimating
                                        ? slideAnim
                                        : dragProgress,
                                    collisionBounce: bounce,
                                    ripple: _rippleController.value,
                                    ringProgress: ringProgress,
                                    celebration: _celebrationController.value,
                                  ),
                                ),
                              );
                            },
                          ),
                          // Floating "+١" subtle pulse
                          AnimatedBuilder(
                            animation: _rippleController,
                            builder: (context, _) {
                              final v = _rippleController.value;
                              if (v <= 0.01 || v >= 0.99) {
                                return const SizedBox.shrink();
                              }
                              return Transform.translate(
                                offset: Offset(0, -14 - v * 42),
                                child: Opacity(
                                  opacity: (1.0 - v).clamp(0.0, 1.0),
                                  child: Text(
                                    isAr ? '+١' : '+1',
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      color: titleColor,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                          Positioned(
                            bottom: 4,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: cardBg.withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: AppColors.goldHairline,
                                  width: 0.8,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.swipe_down_rounded,
                                    size: 14,
                                    color: accentGold,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    isAr
                                        ? 'اضغط أو اسحب لتحريك خرزات المسبحة'
                                        : 'Tap or swipe to slide the beads',
                                    style: TextStyle(
                                      fontSize: 11.2,
                                      color: mutedColor,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Bottom Sakina Control Dock
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 6, 16, 14),
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.goldHairline,
                        width: 0.9,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: isDark
                              ? Colors.black.withValues(alpha: 0.25)
                              : AppColors.deepForestOlive
                                  .withValues(alpha: 0.06),
                          blurRadius: 12,
                          offset: const Offset(0, -2),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // 3 Sakina-Harmonized Bead Material Styles
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children:
                              List.generate(_SakinaBeadStyle.all.length, (i) {
                            final s = _SakinaBeadStyle.all[i];
                            final selected = i == _styleIndex;
                            return Expanded(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                child: GestureDetector(
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _styleIndex = i);
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? AppColors.softGoldTint
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: selected
                                            ? accentGold
                                            : AppColors.goldHairline,
                                        width: selected ? 1.2 : 0.7,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 14,
                                          height: 14,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            gradient: RadialGradient(
                                              center:
                                                  const Alignment(-0.35, -0.35),
                                              colors: [
                                                s.highlight,
                                                s.mid,
                                                s.deep,
                                              ],
                                            ),
                                            border: Border.all(
                                              color: s.spacer
                                                  .withValues(alpha: 0.7),
                                              width: 0.7,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 5),
                                        Flexible(
                                          child: Text(
                                            isAr ? s.nameAr : s.nameEn,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: selected
                                                  ? FontWeight.w800
                                                  : FontWeight.w600,
                                              color: selected
                                                  ? titleColor
                                                  : mutedColor,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 8),
                        // Target Selector + Today's Total + Reset
                        Row(
                          children: [
                            ...([33, 99, 100, 0].map((t) {
                              final selected = target == t;
                              return Padding(
                                padding: const EdgeInsetsDirectional.only(end: 5),
                                child: ChoiceChip(
                                  visualDensity: VisualDensity.compact,
                                  showCheckmark: false,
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
                                    width: 0.7,
                                  ),
                                  onSelected: (_) {
                                    HapticFeedback.selectionClick();
                                    athkar.setTasbihTarget(t);
                                  },
                                ),
                              );
                            })),
                            const Spacer(),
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
                                size: 21,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isAr
                              ? 'إجمالي تسبيحات اليوم: ${ArabicUtils.formatInt(athkar.tasbihTotalToday)}'
                              : 'Today\'s total: ${athkar.tasbihTotalToday}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: mutedColor,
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

class _MisbahaStrandPainter extends CustomPainter {
  final _SakinaBeadStyle style;
  final bool isDark;
  final int count;
  final double slideProgress;
  final double collisionBounce;
  final double ripple;
  final double ringProgress;
  final double celebration;

  const _MisbahaStrandPainter({
    required this.style,
    required this.isDark,
    required this.count,
    required this.slideProgress,
    required this.collisionBounce,
    required this.ripple,
    required this.ringProgress,
    required this.celebration,
  });

  /// Graceful diagonal-arched cord path resembling Fathakironi's Misbaha.
  Offset _pointOnCord(Size size, double t) {
    final p0 = Offset(size.width * 0.62, 10);
    final p1 = Offset(size.width * 0.44, size.height * 0.34);
    final p2 = Offset(size.width * 0.56, size.height * 0.66);
    final p3 = Offset(size.width * 0.38, size.height - 46);
    final u = 1.0 - t;
    return p0 * (u * u * u) +
        p1 * (3 * u * u * t) +
        p2 * (3 * u * t * t) +
        p3 * (t * t * t);
  }

  double _tangentAngle(Size size, double t) {
    final a = _pointOnCord(size, (t - 0.01).clamp(0.0, 1.0));
    final b = _pointOnCord(size, (t + 0.01).clamp(0.0, 1.0));
    return math.atan2(b.dy - a.dy, b.dx - a.dx);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final gapCenter = _pointOnCord(size, 0.52);
    final beadR = (math.min(size.width, size.height) * 0.088).clamp(23.0, 30.0);

    // Subtle progress ring around the central sliding zone
    canvas.drawCircle(
      gapCenter,
      beadR + 18,
      Paint()
        ..color = (isDark ? AppColors.goldLight : AppColors.sandWarmGold)
            .withValues(alpha: isDark ? 0.14 : 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    canvas.drawArc(
      Rect.fromCircle(center: gapCenter, radius: beadR + 18),
      -math.pi / 2,
      2 * math.pi * ringProgress.clamp(0.0, 1.0),
      false,
      Paint()
        ..color = isDark ? AppColors.goldLight : AppColors.sandWarmGold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round,
    );

    // Champagne-gold ripple ring on each Tasbih tap/swipe
    if (ripple > 0.01 && ripple < 0.99) {
      final rr = beadR + 14 + ripple * 46;
      canvas.drawCircle(
        gapCenter,
        rr,
        Paint()
          ..color = (isDark ? AppColors.goldLight : AppColors.sandWarmGold)
              .withValues(alpha: (1.0 - ripple) * 0.48)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );
    }

    // Celebratory champagne-gold sparkle burst on round completion
    if (celebration > 0.01 && celebration < 0.99) {
      final burstR = 42 + celebration * 112;
      final fade = (1.0 - celebration).clamp(0.0, 1.0);
      final burstColor = isDark ? AppColors.goldLight : AppColors.mutedChampagneGold;
      canvas.drawCircle(
        gapCenter,
        burstR,
        Paint()
          ..color = burstColor.withValues(alpha: fade * 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );
      for (var i = 0; i < 14; i++) {
        final angle = (i / 14.0) * 2 * math.pi + celebration * 0.45;
        final pos = Offset(
          gapCenter.dx + math.cos(angle) * burstR,
          gapCenter.dy + math.sin(angle) * burstR,
        );
        canvas.drawCircle(
          pos,
          4.0 * fade + 1.0,
          Paint()..color = burstColor.withValues(alpha: fade * 0.95),
        );
      }
    }

    // Braided silk cord shadow & highlight
    final cordPath = Path();
    const samples = 64;
    for (var i = 0; i <= samples; i++) {
      final pt = _pointOnCord(size, i / samples);
      if (i == 0) {
        cordPath.moveTo(pt.dx, pt.dy);
      } else {
        cordPath.lineTo(pt.dx, pt.dy);
      }
    }
    canvas.drawPath(
      cordPath.shift(const Offset(3, 5)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.2
        ..strokeCap = StrokeCap.round
        ..color = Colors.black.withValues(alpha: isDark ? 0.35 : 0.16),
    );
    canvas.drawPath(
      cordPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.2
        ..strokeCap = StrokeCap.round
        ..color = style.cord,
    );

    // Ornate bottom tassel & top Imam head bead
    _drawTassel(canvas, _pointOnCord(size, 0.965));
    _drawImamBead(canvas, _pointOnCord(size, 0.03), beadR * 0.78, _tangentAngle(size, 0.03));

    // Upper waiting stack (3 beads above the gap; the bottom one glides down on tap/swipe)
    const upperBase = [0.13, 0.255, 0.38];
    for (var i = 0; i < upperBase.length; i++) {
      final beadNumber = count + (upperBase.length - i);
      final isLeading = i == upperBase.length - 1;
      final shift = isLeading ? slideProgress * 0.24 : slideProgress * 0.125;
      final t = (upperBase[i] + shift).clamp(0.06, 0.635);
      final pos = _pointOnCord(size, t);
      final angle = _tangentAngle(size, t);
      final isSpacer = beadNumber > 0 && beadNumber % 11 == 0;
      if (isSpacer) {
        _drawSpacerBead(canvas, pos, beadR * 0.72, angle);
      } else {
        _drawGlossyBead(canvas, pos, beadR, angle, highlightRing: isLeading);
      }
    }

    // Lower counted stack (3 beads below the gap; top one performs collision micro-bounce)
    const lowerBase = [0.635, 0.755, 0.875];
    for (var i = 0; i < lowerBase.length; i++) {
      final beadNumber = count - i;
      if (beadNumber <= 0 && i > 1) continue;
      final bounceShift = i == 0 ? collisionBounce * 0.022 : collisionBounce * 0.01;
      final t = (lowerBase[i] + slideProgress * 0.115 + bounceShift)
          .clamp(0.62, 0.95);
      final pos = _pointOnCord(size, t);
      final angle = _tangentAngle(size, t);
      final isSpacer = beadNumber > 0 && beadNumber % 11 == 0;
      if (isSpacer) {
        _drawSpacerBead(canvas, pos, beadR * 0.72, angle);
      } else {
        _drawGlossyBead(canvas, pos, beadR, angle, highlightRing: false);
      }
    }
  }

  void _drawGlossyBead(
    Canvas canvas,
    Offset center,
    double radius,
    double tangentAngle, {
    required bool highlightRing,
  }) {
    // Realistic soft drop shadow
    canvas.drawCircle(
      center.translate(4, 8),
      radius * 0.94,
      Paint()
        ..color = Colors.black.withValues(alpha: isDark ? 0.45 : 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    // Metallic gold collar caps where the cord enters and exits the bead
    final collarDist = radius * 0.88;
    for (final sign in const [-1.0, 1.0]) {
      final capCenter = Offset(
        center.dx + math.cos(tangentAngle) * collarDist * sign,
        center.dy + math.sin(tangentAngle) * collarDist * sign,
      );
      canvas.save();
      canvas.translate(capCenter.dx, capCenter.dy);
      canvas.rotate(tangentAngle + math.pi / 2);
      final capRect = Rect.fromCenter(
        center: Offset.zero,
        width: radius * 0.56,
        height: radius * 0.22,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(capRect, const Radius.circular(4)),
        Paint()
          ..shader = LinearGradient(
            colors: [
              style.spacerDeep,
              style.spacer,
              Colors.white.withValues(alpha: 0.85),
              style.spacer,
              style.spacerDeep,
            ],
          ).createShader(capRect),
      );
      canvas.restore();
    }

    // Active leading bead subtle golden aura
    if (highlightRing) {
      canvas.drawCircle(
        center,
        radius * 1.18,
        Paint()
          ..color = (isDark ? AppColors.goldLight : AppColors.sandWarmGold)
              .withValues(alpha: 0.24)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
      );
    }

    // Main 3D spherical bead shading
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

    // Subtle metallic rim
    canvas.drawCircle(
      center,
      radius - 0.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = highlightRing ? 1.5 : 0.9
        ..color = style.spacer.withValues(alpha: highlightRing ? 0.72 : 0.30),
    );

    // Primary glossy specular highlight
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(-radius * 0.32, -radius * 0.35),
        width: radius * 0.48,
        height: radius * 0.28,
      ),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.65)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
    );
  }

  void _drawSpacerBead(
    Canvas canvas,
    Offset center,
    double radius,
    double tangentAngle,
  ) {
    canvas.drawCircle(
      center.translate(3, 6),
      radius,
      Paint()
        ..color = Colors.black.withValues(alpha: isDark ? 0.42 : 0.20)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(tangentAngle + math.pi / 2);
    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: radius * 2.1,
      height: radius * 1.15,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(radius * 0.55)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            style.spacerDeep,
            style.spacer,
            Colors.white.withValues(alpha: 0.9),
            style.spacer,
            style.spacerDeep,
          ],
        ).createShader(rect),
    );
    canvas.restore();
  }

  void _drawImamBead(
    Canvas canvas,
    Offset center,
    double size,
    double tangentAngle,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(tangentAngle + math.pi / 2);
    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: size * 0.95,
      height: size * 1.45,
    );
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(size * 0.48));
    canvas.drawRRect(
      rr.shift(const Offset(3, 4)),
      Paint()
        ..color = Colors.black.withValues(alpha: isDark ? 0.4 : 0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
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
    canvas.drawCircle(top, 6.5, Paint()..color = style.spacer);
    for (var i = -5; i <= 5; i++) {
      final spread = i * 2.8;
      final end = Offset(top.dx + spread, top.dy + 34 - i.abs() * 1.2);
      canvas.drawLine(
        top,
        end,
        Paint()
          ..color = style.cord.withValues(alpha: 0.88 - i.abs() * 0.05)
          ..strokeWidth = 1.9
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MisbahaStrandPainter oldDelegate) {
    return oldDelegate.style.id != style.id ||
        oldDelegate.isDark != isDark ||
        oldDelegate.count != count ||
        oldDelegate.slideProgress != slideProgress ||
        oldDelegate.collisionBounce != collisionBounce ||
        oldDelegate.ripple != ripple ||
        oldDelegate.ringProgress != ringProgress ||
        oldDelegate.celebration != celebration;
  }
}
