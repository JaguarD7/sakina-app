import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../providers/settings_provider.dart';

/// Guided Khushu ("جلسة خشوع") breathing and dhikr serenity session.
class KhushuSessionScreen extends StatefulWidget {
  const KhushuSessionScreen({super.key});

  @override
  State<KhushuSessionScreen> createState() => _KhushuSessionScreenState();
}

class _KhushuSessionScreenState extends State<KhushuSessionScreen>
    with SingleTickerProviderStateMixin {
  static const List<String> _dhikrs = [
    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
    'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ',
    'لَا إِلَهَ إِلَّا اللَّهُ',
    'اللَّهُ أَكْبَرُ',
    'أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ',
  ];

  late final AnimationController _breathCtrl;
  Timer? _timer;
  int _selectedMinutes = 3;
  int _remainingSeconds = 180;
  int _dhikrCount = 0;
  int _dhikrIndex = 0;
  bool _running = false;
  bool _inhaling = true;

  @override
  void initState() {
    super.initState();
    _breathCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
      value: 0.45,
    )..addStatusListener((status) {
        if (!_running) return;
        if (status == AnimationStatus.completed) {
          setState(() => _inhaling = false);
          _breathCtrl.reverse();
        } else if (status == AnimationStatus.dismissed) {
          setState(() => _inhaling = true);
          _breathCtrl.forward();
        }
      });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _breathCtrl.dispose();
    super.dispose();
  }

  void _selectDuration(int minutes) {
    HapticFeedback.selectionClick();
    _timer?.cancel();
    _breathCtrl.stop();
    setState(() {
      _selectedMinutes = minutes;
      _remainingSeconds = minutes * 60;
      _running = false;
      _inhaling = true;
      _breathCtrl.value = 0.45;
    });
  }

  void _toggleSession() {
    HapticFeedback.mediumImpact();
    if (_running) {
      _timer?.cancel();
      _breathCtrl.stop();
      setState(() => _running = false);
      return;
    }

    if (_remainingSeconds <= 0) {
      _remainingSeconds = _selectedMinutes * 60;
    }
    setState(() => _running = true);
    if (_inhaling) {
      _breathCtrl.forward();
    } else {
      _breathCtrl.reverse();
    }

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        t.cancel();
        _breathCtrl.stop();
        HapticFeedback.heavyImpact();
        setState(() {
          _remainingSeconds = 0;
          _running = false;
        });
        return;
      }
      setState(() => _remainingSeconds--);
    });
  }

  void _resetSession() {
    HapticFeedback.selectionClick();
    _timer?.cancel();
    _breathCtrl.stop();
    setState(() {
      _remainingSeconds = _selectedMinutes * 60;
      _dhikrCount = 0;
      _dhikrIndex = 0;
      _running = false;
      _inhaling = true;
      _breathCtrl.value = 0.45;
    });
  }

  void _tapCounter(bool haptics) {
    if (haptics) HapticFeedback.lightImpact();
    setState(() {
      _dhikrCount++;
      if (_dhikrCount % 7 == 0) {
        _dhikrIndex = (_dhikrIndex + 1) % _dhikrs.length;
      }
    });
  }

  String _formatClock(int totalSec, bool isAr) {
    final m = (totalSec ~/ 60).toString().padLeft(2, '0');
    final s = (totalSec % 60).toString().padLeft(2, '0');
    final raw = '$m:$s';
    return isAr ? ArabicUtils.formatDigits(raw, arabic: true) : raw;
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final palette = context.palette;
    final isAr = settings.isArabic;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: palette.accentLight,
        title: Text(
          isAr ? 'جلسة خشوع' : 'Khushu Session',
          style: TextStyle(
            fontFamily: isAr ? 'Amiri' : 'Inter',
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: palette.accentLight,
          ),
        ),
        actions: [
          DarkModeToggleButton(
            isDark: settings.isDarkMode,
            darkSurface: true,
            tooltip: isAr ? 'الوضع الليلي' : 'Dark Mode',
            onToggle: settings.toggleDarkMode,
          ),
          const SizedBox(width: 6),
          LanguageTogglePill(
            isArabic: isAr,
            darkSurface: true,
            onToggle: () => settings.setLanguage(isAr ? 'en' : 'ar'),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(gradient: palette.heroGradient),
        child: Stack(
          children: [
            const Positioned.fill(
              child: CustomPaint(
                painter: ArabesquePatternPainter(
                  color: Color(0x14FFFFFF),
                  cellSize: 64,
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Column(
                  children: [
                    // Duration chips
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (final m in [3, 5, 10])
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 5),
                            child: ChoiceChip(
                              showCheckmark: false,
                              label: Text(
                                isAr
                                    ? '${ArabicUtils.formatInt(m, arabic: true)} دقائق'
                                    : '$m min',
                              ),
                              selected: _selectedMinutes == m,
                              selectedColor: palette.accentLight,
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.12),
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.25),
                              ),
                              labelStyle: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
                                color: _selectedMinutes == m
                                    ? palette.primaryDark
                                    : Colors.white,
                              ),
                              onSelected: (_) => _selectDuration(m),
                            ),
                          ),
                      ],
                    ),

                    const Spacer(),

                    // Breathing mandala orb
                    GestureDetector(
                      onTap: () => _tapCounter(settings.tasbihHapticsEnabled),
                      child: AnimatedBuilder(
                        animation: _breathCtrl,
                        builder: (context, _) {
                          final scale = 0.72 + (_breathCtrl.value * 0.34);
                          final progress = 0.65 + (_breathCtrl.value * 0.35);
                          return SizedBox(
                            width: 248,
                            height: 248,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Transform.scale(
                                  scale: scale,
                                  child: Container(
                                    width: 230,
                                    height: 230,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: RadialGradient(
                                        colors: [
                                          palette.accentLight
                                              .withValues(alpha: 0.28),
                                          Colors.white.withValues(alpha: 0.04),
                                        ],
                                      ),
                                    ),
                                    child: CustomPaint(
                                      painter: IslamicMandalaPainter(
                                        progress: progress,
                                        primaryGold: palette.accentLight,
                                        secondaryOlive: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      _remainingSeconds == 0
                                          ? (isAr ? 'اكتملت الجلسة' : 'Complete')
                                          : (_running
                                              ? (_inhaling
                                                  ? (isAr ? 'شهيق...' : 'Inhale...')
                                                  : (isAr ? 'زفير...' : 'Exhale...'))
                                              : (isAr
                                                  ? 'تنفّس بهدوء'
                                                  : 'Ready')),
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: palette.accentLight,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      _formatClock(_remainingSeconds, isAr),
                                      style: const TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 38,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                        fontFeatures: [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      isAr
                                          ? 'التسبيحات: ${ArabicUtils.formatInt(_dhikrCount, arabic: true)}'
                                          : 'Dhikr taps: $_dhikrCount',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white
                                            .withValues(alpha: 0.8),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 18),

                    // Rotating dhikr phrase
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: Directionality(
                        key: ValueKey<int>(_dhikrIndex),
                        textDirection: TextDirection.rtl,
                        child: Text(
                          _dhikrs[_dhikrIndex],
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 25,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isAr
                          ? 'اضغط على الدائرة للتسبيح أثناء التنفس (٤ ثوانٍ شهيق • ٤ زفير)'
                          : 'Tap the mandala to count dhikr (4s inhale • 4s exhale)',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.72),
                      ),
                    ),

                    const Spacer(),

                    // Start / Pause / Reset controls
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.4),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            onPressed: _resetSession,
                            icon: const Icon(Icons.replay_rounded, size: 20),
                            label: Text(
                              isAr ? 'إعادة' : 'Reset',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: palette.accentLight,
                              foregroundColor: palette.primaryDark,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            onPressed: _toggleSession,
                            icon: Icon(
                              _running
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              size: 22,
                            ),
                            label: Text(
                              _running
                                  ? (isAr ? 'إيقاف مؤقت' : 'Pause')
                                  : (isAr ? 'ابدأ الجلسة' : 'Start Session'),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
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
