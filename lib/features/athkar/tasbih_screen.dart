import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../data/models/athkar_models.dart';
import '../../providers/athkar_provider.dart';
import '../../providers/settings_provider.dart';

/// Immersive full-screen Digital Tasbih (المسبحة الإلكترونية)
/// with animated ripple orb, target selection, haptic feedback, click sound, and auto-save.
class TasbihScreen extends StatefulWidget {
  const TasbihScreen({super.key});

  @override
  State<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<TasbihScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rippleController;

  @override
  void initState() {
    super.initState();
    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
  }

  @override
  void dispose() {
    _rippleController.dispose();
    super.dispose();
  }

  Future<void> _onTapOrb(
    AthkarProvider athkar,
    SettingsProvider settings,
  ) async {
    if (settings.tasbihHapticsEnabled) {
      HapticFeedback.lightImpact();
    }
    if (settings.tasbihSoundEnabled) {
      SystemSound.play(SystemSoundType.click);
    }
    _rippleController.forward(from: 0);
    final hitTarget = await athkar.incrementTasbih();
    if (hitTarget && settings.tasbihHapticsEnabled) {
      HapticFeedback.heavyImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final athkar = context.watch<AthkarProvider>();
    final isAr = settings.isArabic;
    final preset = athkar.activePreset;
    final count = athkar.tasbihCount;
    final target = athkar.tasbihTarget;
    final progress = target > 0 ? ((count % target) / target) : 0.0;
    final displayProgress =
        (target > 0 && count > 0 && count % target == 0) ? 1.0 : progress;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF2E4B39),
              AppColors.deepForestOlive,
              AppColors.deepForestOliveDark,
            ],
          ),
        ),
        child: Stack(
          children: [
            const Positioned.fill(
              child: CustomPaint(
                painter: ArabesquePatternPainter(color: Color(0x0CD4AF37)),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  // Top Bar
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            color: AppColors.warmOffWhite,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            isAr ? 'المسبحة الإلكترونية' : 'Digital Tasbih',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              color: AppColors.mutedChampagneGold,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: isAr ? 'صوت النقر' : 'Click sound',
                          onPressed: () => settings
                              .setTasbihSound(!settings.tasbihSoundEnabled),
                          icon: Icon(
                            settings.tasbihSoundEnabled
                                ? Icons.volume_up_rounded
                                : Icons.volume_off_rounded,
                            color: AppColors.warmOffWhite,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Preset Selector Chips
                  SizedBox(
                    height: 44,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      itemCount: TasbihPreset.presets.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final p = TasbihPreset.presets[index];
                        final selected = p.id == preset.id;
                        return ChoiceChip(
                          label: Text(
                            isAr ? p.phraseAr : p.phraseEn,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? AppColors.deepForestOlive
                                  : AppColors.warmOffWhite,
                            ),
                          ),
                          selected: selected,
                          selectedColor: AppColors.mutedChampagneGold,
                          backgroundColor: Colors.white.withValues(alpha: 0.10),
                          side: BorderSide(
                            color: selected
                                ? AppColors.mutedChampagneGold
                                : Colors.white.withValues(alpha: 0.2),
                          ),
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            athkar.setTasbihPreset(p);
                          },
                        );
                      },
                    ),
                  ),

                  const Spacer(),

                  // Active Dhikr Phrase
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      children: [
                        Text(
                          preset.phraseAr,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            color: AppColors.warmOffWhite,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          preset.reference,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.mutedChampagneGold.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Spacer(),

                  // Interactive Tap Orb
                  GestureDetector(
                    onTap: () => _onTapOrb(athkar, settings),
                    child: AnimatedBuilder(
                      animation: _rippleController,
                      builder: (context, child) {
                        final pulse =
                            1.0 - math.sin(_rippleController.value * math.pi) * 0.045;
                        return Transform.scale(
                          scale: pulse,
                          child: SizedBox(
                            width: 248,
                            height: 248,
                            child: CustomPaint(
                              painter: _TasbihOrbPainter(
                                progress: displayProgress,
                                ripple: _rippleController.value,
                              ),
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      ArabicUtils.formatInt(count, arabic: isAr),
                                      style: const TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 58,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.pureWhite,
                                        height: 1.0,
                                      ),
                                    ),
                                    if (target > 0) ...[
                                      const SizedBox(height: 8),
                                      Text(
                                        isAr
                                            ? 'من ${ArabicUtils.formatInt(target)}'
                                            : 'of $target',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          color: AppColors.mutedChampagneGold,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 12),
                                    Text(
                                      isAr ? 'اضغط للتسبيح' : 'Tap to count',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.whiteMuted
                                            .withValues(alpha: 0.65),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  const Spacer(),

                  // Target Controls & Reset
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [33, 99, 100, 0].map((t) {
                            final selected = target == t;
                            return Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 5),
                              child: ChoiceChip(
                                label: Text(
                                  t == 0
                                      ? '∞'
                                      : ArabicUtils.formatInt(t, arabic: isAr),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: selected
                                        ? AppColors.deepForestOlive
                                        : AppColors.warmOffWhite,
                                  ),
                                ),
                                selected: selected,
                                selectedColor: AppColors.mutedChampagneGold,
                                backgroundColor:
                                    Colors.white.withValues(alpha: 0.10),
                                side: BorderSide.none,
                                onSelected: (_) {
                                  HapticFeedback.selectionClick();
                                  athkar.setTasbihTarget(t);
                                },
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              isAr
                                  ? 'إجمالي اليوم: ${ArabicUtils.formatInt(athkar.tasbihTotalToday)}'
                                  : 'Today total: ${athkar.tasbihTotalToday}',
                              style: TextStyle(
                                color: AppColors.whiteMuted.withValues(alpha: 0.8),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () {
                                HapticFeedback.mediumImpact();
                                athkar.resetTasbih();
                              },
                              icon: const Icon(
                                Icons.refresh_rounded,
                                color: AppColors.mutedChampagneGold,
                                size: 18,
                              ),
                              label: Text(
                                isAr ? 'تصفير' : 'Reset',
                                style: const TextStyle(
                                  color: AppColors.mutedChampagneGold,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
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

class _TasbihOrbPainter extends CustomPainter {
  final double progress;
  final double ripple;

  const _TasbihOrbPainter({required this.progress, required this.ripple});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseR = size.width * 0.42;

    if (ripple > 0.01 && ripple < 0.99) {
      final rippleR = baseR + ripple * 28;
      canvas.drawCircle(
        center,
        rippleR,
        Paint()
          ..color = AppColors.mutedChampagneGold
              .withValues(alpha: (1 - ripple) * 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }

    // Inner glass orb fill
    canvas.drawCircle(
      center,
      baseR - 8,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.calmSageGreen.withValues(alpha: 0.52),
            AppColors.deepForestOliveDark.withValues(alpha: 0.85),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: baseR)),
    );

    // Subtle track
    canvas.drawCircle(
      center,
      baseR,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.14)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7,
    );

    // Active gold progress arc
    final sweep = 2 * math.pi * progress.clamp(0.0, 1.0);
    if (sweep > 0.01) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: baseR),
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..color = AppColors.mutedChampagneGold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7.5
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TasbihOrbPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.ripple != ripple;
}
