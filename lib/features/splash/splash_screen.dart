import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../providers/settings_provider.dart';
import '../shell/main_shell.dart';

/// Serene luxury splash sequence that automatically transitions into the app:
/// - Deep emerald arabesque background framed by a golden pointed Mihrab arch
/// - Blooming mandala + ambient golden particles
/// - User's custom Sakina app logo (`assets/images/sakina_logo.png`) with soft gold halo
/// - Bilingual brand calligraphy: "سَكِينَة" + tracked "SAKINA" + Quranic subtitle
/// - Auto-advances smoothly into [MainShell] with zero buttons required
class SplashScreen extends StatefulWidget {
  final Duration totalDuration;

  const SplashScreen({
    super.key,
    this.totalDuration = const Duration(milliseconds: 2200),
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
      duration: const Duration(milliseconds: 1850),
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
      curve: const Interval(0.16, 0.58, curve: Curves.easeInOutCubic),
    );
    _emblemScale = Tween<double>(begin: 0.82, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.16, 0.64, curve: Curves.easeOutBack),
      ),
    );
    _titleOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.36, 0.72, curve: Curves.easeInOutCubic),
    );
    _subtitleOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.54, 0.96, curve: Curves.easeInOutCubic),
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
        transitionDuration: const Duration(milliseconds: 580),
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
            center: Alignment(0, -0.06),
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

            // Animated particles + blooming mandala behind center logo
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
                          size: const Size(276, 276),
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

            // Centered custom logo, bilingual name, and Quranic subtitle
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 36),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FadeTransition(
                      opacity: _emblemOpacity,
                      child: ScaleTransition(
                        scale: _emblemScale,
                        child: Hero(
                          tag: 'sakina_emblem',
                          child: Container(
                            width: 144,
                            height: 144,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(34),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.mutedChampagneGold
                                      .withValues(alpha: 0.28),
                                  blurRadius: 34,
                                  spreadRadius: 2,
                                ),
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.35),
                                  blurRadius: 22,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Image.asset(
                              'assets/images/sakina_logo.png',
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    FadeTransition(
                      opacity: _titleOpacity,
                      child: Column(
                        children: [
                          ShaderMask(
                            shaderCallback: (bounds) =>
                                AppColors.goldGradient.createShader(bounds),
                            child: const Text(
                              AppStrings.appNameAr,
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 56,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                height: 1.08,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'SAKINA',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 5.5,
                              color: AppColors.goldLight.withValues(alpha: 0.90),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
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
