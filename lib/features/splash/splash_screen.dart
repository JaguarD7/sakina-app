import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../providers/settings_provider.dart';
import '../shell/main_shell.dart';

/// Luxury welcome & splash sequence matching the user's reference design:
/// - Deep emerald arabesque background framed by a golden pointed Mihrab arch
/// - Blooming mandala + ambient golden particles
/// - Exact Sakina crescent / pointed arch / open Quran on Rehal emblem
/// - Calligraphic gold "سَكِينَة" + Quranic subtitle
/// - Metallic warm-gold CTA button "ابدأ رحلتك الإيمانية" (also auto-advances smoothly)
class SplashScreen extends StatefulWidget {
  final Duration totalDuration;

  const SplashScreen({
    super.key,
    this.totalDuration = const Duration(milliseconds: 2800),
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _mandalaProgress;
  late final Animation<double> _particleProgress;
  late final Animation<double> _emblemOpacity;
  late final Animation<double> _emblemScale;
  late final Animation<double> _titleOpacity;
  late final Animation<double> _subtitleOpacity;
  Timer? _navTimer;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    _mandalaProgress = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.62, curve: Curves.easeInOutCubic),
    );
    _particleProgress = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.10, 0.88, curve: Curves.easeOutCubic),
    );
    _emblemOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.20, 0.62, curve: Curves.easeInOutCubic),
    );
    _emblemScale = Tween<double>(begin: 0.78, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.20, 0.66, curve: Curves.easeOutBack),
      ),
    );
    _titleOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.38, 0.74, curve: Curves.easeInOutCubic),
    );
    _subtitleOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.56, 0.96, curve: Curves.easeInOutCubic),
    );

    _controller.forward();
    _navTimer = Timer(widget.totalDuration, _goToHome);
  }

  void _goToHome() {
    if (_navigated || !mounted) return;
    _navigated = true;
    _navTimer?.cancel();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 620),
        pageBuilder: (_, animation, _) => FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: Curves.easeInOutCubic,
          ),
          child: const MainShell(),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider?>();
    final isAr = settings?.isArabic ?? true;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.08),
            radius: 1.15,
            colors: [
              Color(0xFF2D4F39),
              AppColors.deepForestOlive,
              AppColors.deepForestOliveDark,
            ],
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Subtle arabesque background veil
            const Positioned.fill(
              child: CustomPaint(
                painter: ArabesquePatternPainter(
                  color: Color(0x10D4AF37),
                  cellSize: 60,
                ),
              ),
            ),

            // Ornate double-line golden Islamic Mihrab arch frame
            const Positioned.fill(
              child: SafeArea(
                bottom: false,
                child: CustomPaint(
                  painter: MihrabArchFramePainter(),
                ),
              ),
            ),

            // Top bilingual pill on welcome screen (Arabic primary ↔ English)
            if (settings != null)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: LanguageTogglePill(
                        isArabic: isAr,
                        darkSurface: true,
                        onToggle: () {
                          _navTimer?.cancel();
                          settings.setLanguage(isAr ? 'en' : 'ar');
                        },
                      ),
                    ),
                  ),
                ),
              ),

            // Animated particles + blooming mandala behind center emblem
            AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return SizedBox(
                  width: 320,
                  height: 320,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: const Size(320, 320),
                        painter: GoldenParticlesPainter(
                          progress: _particleProgress.value,
                        ),
                      ),
                      Transform.rotate(
                        angle: _mandalaProgress.value * (math.pi / 12),
                        child: CustomPaint(
                          size: const Size(270, 270),
                          painter: IslamicMandalaPainter(
                            progress: _mandalaProgress.value,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            // Center emblem, stylized calligraphy, Quranic subtitle, and CTA button
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(36, 48, 36, 36),
                child: Column(
                  children: [
                    const Spacer(flex: 3),
                    FadeTransition(
                      opacity: _emblemOpacity,
                      child: ScaleTransition(
                        scale: _emblemScale,
                        child: Hero(
                          tag: 'sakina_emblem',
                          child: SizedBox(
                            width: 142,
                            height: 142,
                            child: const CustomPaint(
                              painter: OpenQuranEmblemPainter(),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    FadeTransition(
                      opacity: _titleOpacity,
                      child: ShaderMask(
                        shaderCallback: (bounds) =>
                            AppColors.goldGradient.createShader(bounds),
                        child: const Text(
                          AppStrings.appNameAr,
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 60,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            height: 1.12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    FadeTransition(
                      opacity: _subtitleOpacity,
                      child: Text(
                        isAr ? AppStrings.taglineAr : AppStrings.taglineEn,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: isAr ? 'Amiri' : 'Inter',
                          fontSize: isAr ? 20 : 14.5,
                          color: AppColors.warmOffWhite.withValues(alpha: 0.92),
                          height: 1.55,
                        ),
                      ),
                    ),
                    const Spacer(flex: 3),
                    FadeTransition(
                      opacity: _subtitleOpacity,
                      child: SizedBox(
                        width: double.infinity,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: AppColors.buttonGoldGradient,
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.28),
                                blurRadius: 14,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () {
                                HapticFeedback.lightImpact();
                                _goToHome();
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 15),
                                child: Text(
                                  isAr
                                      ? 'ابدأ رحلتك الإيمانية'
                                      : 'Begin Your Spiritual Journey',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.deepForestOliveDark,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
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
  }
}
