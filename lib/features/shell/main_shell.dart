import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/prayer_models.dart';
import '../../providers/adhan_audio_provider.dart';
import '../../providers/athkar_provider.dart';
import '../../providers/mosque_provider.dart';
import '../../providers/prayer_provider.dart';
import '../../providers/quran_provider.dart';
import '../../providers/settings_provider.dart';
import '../../services/home_widget_bridge.dart';
import '../athkar/athkar_screen.dart';
import '../home/home_screen.dart';
import '../prayer/prayer_qibla_screen.dart';
import '../prayer/qibla_screen.dart';
import '../quran/quran_screen.dart';
import '../quran/surah_reader_screen.dart';
import '../settings/settings_screen.dart';
import '../spiritual/hadith_screen.dart';

/// Persistent 6-tab navigation shell with dedicated Prayer Times & Qibla tabs,
/// widget deep-link routing, and lifecycle GPS sync.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  StreamSubscription<Uri?>? _widgetClickSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initWidgetDeepLinks();
  }

  void _initWidgetDeepLinks() {
    if (kIsWeb) return;
    try {
      HomeWidgetBridge.initiallyLaunchedFromHomeWidget().then((uri) {
        if (uri != null && mounted) _handleDeepLink(uri);
      }).catchError((_) {});
      _widgetClickSub = HomeWidgetBridge.widgetClicked.listen(
        (uri) {
          if (uri != null && mounted) _handleDeepLink(uri);
        },
        onError: (_) {},
      );
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      unawaited(context.read<AthkarProvider>().reconcileFromWidget());
      unawaited(context.read<MosqueProvider>().refreshStatus());
      unawaited(
        context
            .read<PrayerProvider>()
            .autoRefreshLocationIfNeeded(requestPermission: false),
      );
    }
  }

  void _handleDeepLink(Uri uri) {
    if (uri.scheme != 'sakina') return;
    switch (uri.host) {
      case 'prayers':
        _switchTab(3);
        break;
      case 'qibla':
        _switchTab(4);
        break;
      case 'athkar':
        _switchTab(2);
        break;
      case 'hadith':
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const HadithScreen()),
          );
        });
        break;
      case 'ayah':
        _switchTab(1);
        final s = int.tryParse(uri.queryParameters['surah'] ?? '');
        final a = int.tryParse(uri.queryParameters['ayah'] ?? '');
        if (s != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            final qp = context.read<QuranProvider>();
            final surah = qp.surahByNumber(s);
            if (surah != null) {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SurahReaderScreen(
                    surah: surah,
                    initialAyah: a ?? 1,
                  ),
                ),
              );
            }
          });
        }
        break;
    }
  }

  void _switchTab(int index) {
    if (index == _selectedIndex) return;
    HapticFeedback.selectionClick();
    final prayer = context.read<PrayerProvider>();
    final entersGeoTab = index == 3 || index == 4;
    final leavesGeoTab = (_selectedIndex == 3 || _selectedIndex == 4) && !entersGeoTab;

    setState(() => _selectedIndex = index);

    if (entersGeoTab && prayer.autoLocation) {
      unawaited(prayer.autoRefreshLocationIfNeeded(requestPermission: true));
      prayer.startLiveQiblaLocationTracking();
    } else if (leavesGeoTab) {
      prayer.stopLiveQiblaLocationTracking();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _widgetClickSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final isAr = settings.isArabic;
    final isDark = settings.isDarkMode;

    final screens = [
      HomeScreen(onNavigateTab: _switchTab),
      const QuranScreen(),
      const AthkarScreen(),
      const PrayerQiblaScreen(),
      const QiblaScreen(),
      const SettingsScreen(),
    ];

    final navItems = [
      _NavItem(
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        label: isAr ? 'الرئيسية' : 'Home',
      ),
      _NavItem(
        icon: Icons.menu_book_outlined,
        activeIcon: Icons.menu_book_rounded,
        label: isAr ? 'القرآن' : 'Quran',
      ),
      _NavItem(
        icon: Icons.spa_outlined,
        activeIcon: Icons.spa_rounded,
        label: isAr ? 'الأذكار' : 'Athkar',
      ),
      _NavItem(
        icon: Icons.schedule_rounded,
        activeIcon: Icons.watch_later_rounded,
        label: isAr ? 'المواقيت' : 'Prayer',
      ),
      _NavItem(
        icon: Icons.explore_outlined,
        activeIcon: Icons.explore_rounded,
        label: isAr ? 'القبلة' : 'Qibla',
      ),
      _NavItem(
        icon: Icons.more_horiz_rounded,
        activeIcon: Icons.more_horiz_rounded,
        label: isAr ? 'المزيد' : 'More',
      ),
    ];

    final activeFg = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final inactiveFg = isDark ? AppColors.nightMuted : AppColors.mutedOlive;
    final activePill = isDark
        ? AppColors.goldLight.withValues(alpha: 0.16)
        : AppColors.pastelSage.withValues(alpha: 0.72);

    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
            index: _selectedIndex,
            children: screens,
          ),
          Consumer<AdhanAudioProvider>(
            builder: (context, adhan, _) {
              final m = adhan.playingMuezzin;
              if (!adhan.isActive || m == null) return const SizedBox.shrink();
              final p = adhan.activePrayer;
              final title = p != null
                  ? (isAr
                      ? 'حان الآن موعد صلاة ${p.label(isArabic: true)}'
                      : 'Time for ${p.label(isArabic: false)} Prayer')
                  : (isAr ? 'معاينة صوت الأذان' : 'Adhan Preview');
              return SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                  child: Material(
                    color: Colors.transparent,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        gradient: AppColors.heroGradient,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: AppColors.mutedChampagneGold,
                          width: 1.1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.3),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.mosque_rounded,
                            color: AppColors.mutedChampagneGold,
                            size: 24,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.goldLight,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  m.label(isArabic: isAr),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.warmOffWhite,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (adhan.isLoading)
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 6),
                              child: SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.goldLight,
                                ),
                              ),
                            ),
                          FilledButton.tonal(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.mutedChampagneGold,
                              foregroundColor: AppColors.deepForestOliveDark,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              minimumSize: const Size(0, 32),
                            ),
                            onPressed: adhan.stop,
                            child: Text(
                              isAr ? 'إيقاف' : 'Stop',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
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
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.nightCard : AppColors.softCardElevated,
          border: Border(
            top: BorderSide(
              color: isDark
                  ? AppColors.sandWarmGold.withValues(alpha: 0.35)
                  : AppColors.goldHairline,
              width: 0.9,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? Colors.black.withValues(alpha: 0.32)
                  : AppColors.deepForestOlive.withValues(alpha: 0.06),
              blurRadius: 16,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(navItems.length, (i) {
                final item = navItems[i];
                final active = i == _selectedIndex;
                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _switchTab(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      decoration: BoxDecoration(
                        color: active ? activePill : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            active ? item.activeIcon : item.icon,
                            size: 20,
                            color: active ? activeFg : inactiveFg,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight:
                                  active ? FontWeight.w800 : FontWeight.w500,
                              color: active ? activeFg : inactiveFg,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}
