import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'data/models/spiritual_models.dart';
import 'data/repositories/quran_repository.dart';
import 'features/splash/splash_screen.dart';
import 'providers/adhan_audio_provider.dart';
import 'providers/athkar_provider.dart';
import 'providers/mosque_provider.dart';
import 'providers/prayer_provider.dart';
import 'providers/quran_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/spiritual_provider.dart';
import 'providers/update_provider.dart';
import 'services/location_service.dart';
import 'services/notification_service.dart';
import 'services/prayer_service.dart';
import 'services/storage_service.dart';
import 'services/update_service.dart';
import 'services/widget_sync_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final storage = StorageService();
  await storage.init();

  final notificationService = NotificationService();
  await notificationService.init();

  runApp(
    SakinaApp(
      storage: storage,
      notificationService: notificationService,
      quranRepository: QuranRepository(),
    ),
  );
}

class SakinaApp extends StatelessWidget {
  final StorageService storage;
  final NotificationService notificationService;
  final QuranRepository quranRepository;
  final Widget? homeOverride;

  const SakinaApp({
    super.key,
    required this.storage,
    required this.notificationService,
    required this.quranRepository,
    this.homeOverride,
  });

  @override
  Widget build(BuildContext context) {
    final widgetSyncService = WidgetSyncService();

    return MultiProvider(
      providers: [
        Provider<NotificationService>.value(value: notificationService),
        ChangeNotifierProvider<SettingsProvider>(
          create: (_) {
            final settings = SettingsProvider(storage);
            unawaited(
              notificationService.scheduleHourlyAthkar(
                enabled: settings.hourlyAthkarEnabled,
                intervalHours: settings.athkarIntervalHours,
                isArabic: settings.isArabic,
              ),
            );
            unawaited(
              notificationService.scheduleHourlyHadiths(
                enabled: settings.hourlyHadithEnabled,
                intervalHours: settings.hadithIntervalHours,
                isArabic: settings.isArabic,
              ),
            );
            return settings;
          },
        ),
        ChangeNotifierProvider<UpdateProvider>(
          create: (ctx) => UpdateProvider(
            service: UpdateService(),
            settings: ctx.read<SettingsProvider>(),
          ),
        ),
        ChangeNotifierProvider<AdhanAudioProvider>(
          create: (_) => AdhanAudioProvider(),
        ),
        ChangeNotifierProvider<QuranProvider>(
          create: (ctx) {
            final adhan = ctx.read<AdhanAudioProvider>();
            final quran = QuranProvider(
              repository: quranRepository,
              storage: storage,
              widgetSyncService: widgetSyncService,
              settings: ctx.read<SettingsProvider>(),
            );
            quran.onWillPlay = () => unawaited(adhan.stop());
            adhan.onWillPlay = () => unawaited(quran.stopAudio());
            return quran;
          },
        ),
        ChangeNotifierProvider<PrayerProvider>(
          create: (ctx) {
            final adhan = ctx.read<AdhanAudioProvider>();
            final settings = ctx.read<SettingsProvider>();
            final prayer = PrayerProvider(
              storage: storage,
              prayerService: PrayerService(),
              locationService: LocationService(),
              notificationService: notificationService,
              widgetSyncService: widgetSyncService,
              settings: settings,
              onPrayerTimeReached: (prayer, muezzin) {
                unawaited(
                  adhan.playLiveAdhan(muezzin: muezzin, prayer: prayer),
                );
              },
            );
            final nafilah = SpiritualTimeCalculator.compute(prayer.schedule);
            unawaited(
              notificationService.scheduleSpiritualReminders(
                fridayKahf: settings.fridayKahfReminder,
                nightlyMulk: settings.nightlyMulkReminder,
                lastThird: settings.lastThirdReminder,
                monThuFasting: settings.monThuFastingReminder,
                lastThirdTime: nafilah.lastThirdStart,
                isArabic: settings.isArabic,
              ),
            );
            return prayer;
          },
        ),
        ChangeNotifierProvider<AthkarProvider>(
          create: (ctx) => AthkarProvider(
            storage: storage,
            widgetSyncService: widgetSyncService,
            settings: ctx.read<SettingsProvider>(),
          ),
        ),
        ChangeNotifierProvider<MosqueProvider>(
          create: (_) => MosqueProvider(storage: storage),
        ),
        ChangeNotifierProvider<SpiritualProvider>(
          create: (_) => SpiritualProvider(storage),
        ),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          return MaterialApp(
            title: 'سكينة • Sakina',
            debugShowCheckedModeBanner: false,
            locale: settings.locale,
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
            ],
            theme: AppTheme.buildLightTheme(
              isArabic: settings.isArabic,
              style: settings.themeStyle,
            ),
            darkTheme: AppTheme.buildDarkTheme(
              isArabic: settings.isArabic,
              style: settings.themeStyle,
            ),
            themeMode: settings.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            home: homeOverride ?? const SplashScreen(),
          );
        },
      ),
    );
  }
}
