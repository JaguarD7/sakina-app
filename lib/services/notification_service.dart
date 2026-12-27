import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../data/models/prayer_models.dart';

/// Manages local prayer alerts & per-Muezzin custom Adhan sound channels
/// across Android (`res/raw/adhan_<id>.mp3`) and iOS (`adhan_<id>.caf`).
class NotificationService {
  static const String channelTakbeer = 'sakina_takbeer_v2';
  static const String channelAlert = 'sakina_alert';

  static String adhanChannelId(MuezzinVoice muezzin) =>
      'sakina_adhan_${muezzin.id}';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final Set<String> _createdChannels = <String>{};
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized || kIsWeb) return;
    try {
      tz_data.initializeTimeZones();
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: androidInit,
          iOS: darwinInit,
        ),
      );

      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        await android.createNotificationChannel(
          const AndroidNotificationChannel(
            channelTakbeer,
            'تكبير الصلاة',
            description: 'تنبيهات دخول وقت الصلاة بالتكبير',
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
            sound: RawResourceAndroidNotificationSound(
              MuezzinVoice.takbeerRawResource,
            ),
            audioAttributesUsage: AudioAttributesUsage.alarm,
          ),
        );
        _createdChannels.add(channelTakbeer);

        await android.createNotificationChannel(
          const AndroidNotificationChannel(
            channelAlert,
            'إشعارات الصلاة',
            description: 'تذكير هادئ بمواعيد الصلوات',
            importance: Importance.defaultImportance,
          ),
        );
        _createdChannels.add(channelAlert);

        await _ensureAdhanChannel(
          MuezzinVoice.byId(MuezzinVoice.defaultMainId),
        );
      }
      _initialized = true;
    } catch (_) {
      // Safe no-op in unit/widget tests or unsupported hosts.
    }
  }

  Future<void> _ensureAdhanChannel(MuezzinVoice muezzin) async {
    final channelId = adhanChannelId(muezzin);
    if (_createdChannels.contains(channelId)) return;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;
    await android.createNotificationChannel(
      AndroidNotificationChannel(
        channelId,
        'أذان • ${muezzin.nameAr}',
        description: 'إشعارات دخول وقت الصلاة بصوت ${muezzin.nameAr}',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        sound: RawResourceAndroidNotificationSound(muezzin.androidRawResource),
        audioAttributesUsage: AudioAttributesUsage.alarm,
      ),
    );
    _createdChannels.add(channelId);
  }

  Future<void> requestPermissions() async {
    if (kIsWeb) return;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.requestNotificationsPermission();
      await android?.requestExactAlarmsPermission();

      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      await ios?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
    } catch (_) {}
  }

  NotificationDetails _detailsForMode({
    required PrayerAlertMode mode,
    required MuezzinVoice muezzin,
    required String body,
  }) {
    switch (mode) {
      case PrayerAlertMode.adhan:
        return NotificationDetails(
          android: AndroidNotificationDetails(
            adhanChannelId(muezzin),
            'أذان • ${muezzin.nameAr}',
            channelDescription: body,
            importance: Importance.max,
            priority: Priority.max,
            playSound: true,
            enableVibration: true,
            sound: RawResourceAndroidNotificationSound(
              muezzin.androidRawResource,
            ),
            audioAttributesUsage: AudioAttributesUsage.alarm,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
            sound: muezzin.iosSoundFile,
          ),
        );
      case PrayerAlertMode.takbeer:
        return NotificationDetails(
          android: AndroidNotificationDetails(
            channelTakbeer,
            'تكبير الصلاة',
            channelDescription: body,
            importance: Importance.max,
            priority: Priority.max,
            playSound: true,
            enableVibration: true,
            sound: const RawResourceAndroidNotificationSound(
              MuezzinVoice.takbeerRawResource,
            ),
            audioAttributesUsage: AudioAttributesUsage.alarm,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
            sound: MuezzinVoice.takbeerIosSoundFile,
          ),
        );
      case PrayerAlertMode.notification:
      case PrayerAlertMode.silent:
        return NotificationDetails(
          android: AndroidNotificationDetails(
            channelAlert,
            'إشعارات الصلاة',
            channelDescription: body,
            importance: Importance.high,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        );
    }
  }

  Future<void> schedulePrayerAlerts({
    required DayPrayerSchedule schedule,
    required Map<PrayerName, PrayerAlertMode> modes,
    required MuezzinVoice Function(PrayerName) muezzinForPrayer,
    required bool isArabic,
  }) async {
    if (!_initialized || kIsWeb) return;
    try {
      await _plugin.cancelAll();
      final now = DateTime.now();

      for (final entry in schedule.entries) {
        if (!entry.name.isObligatory) continue;
        final mode = modes[entry.name] ?? PrayerAlertMode.notification;
        if (mode == PrayerAlertMode.silent) continue;

        var scheduled = entry.time;
        if (!scheduled.isAfter(now)) {
          scheduled = scheduled.add(const Duration(days: 1));
        }
        final tzTime = tz.TZDateTime.from(scheduled, tz.local);

        final muezzin = muezzinForPrayer(entry.name);
        if (mode == PrayerAlertMode.adhan) {
          await _ensureAdhanChannel(muezzin);
        }

        final title = isArabic
            ? 'حان الآن موعد صلاة ${entry.name.label(isArabic: true)}'
            : 'Time for ${entry.name.label(isArabic: false)} Prayer';
        final body = mode == PrayerAlertMode.adhan
            ? (isArabic
                ? 'بصوت ${muezzin.nameAr} • أقم صلاتك تنعم بالسكينة'
                : 'Adhan by ${muezzin.nameEn} • Establish your prayer in peace')
            : (isArabic
                ? 'أقم صلاتك تنعم بالسكينة والطمأنينة'
                : 'Establish your prayer and find peace in remembrance of Allah');

        final details = _detailsForMode(
          mode: mode,
          muezzin: muezzin,
          body: body,
        );

        try {
          await _plugin.zonedSchedule(
            id: 100 + entry.name.index,
            title: title,
            body: body,
            scheduledDate: tzTime,
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            matchDateTimeComponents: DateTimeComponents.time,
          );
        } catch (_) {
          // Graceful fallback if exact alarm permission is withheld by OEM/user
          await _plugin.zonedSchedule(
            id: 100 + entry.name.index,
            title: title,
            body: body,
            scheduledDate: tzTime,
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            matchDateTimeComponents: DateTimeComponents.time,
          );
        }
      }
    } catch (_) {}
  }

  Future<void> showTestAlert({
    required bool isArabic,
    required MuezzinVoice muezzin,
  }) async {
    if (!_initialized) {
      await init();
    }
    if (!_initialized || kIsWeb) return;
    try {
      await requestPermissions();
      await _ensureAdhanChannel(muezzin);
      final body = isArabic
          ? 'بصوت ${muezzin.nameAr} • الأذان والتنبيهات تعمل بنجاح'
          : 'Adhan by ${muezzin.nameEn} • Prayer alerts are working beautifully.';
      await _plugin.show(
        id: 999,
        title: isArabic ? 'تجربة الأذان — سَكِينَة' : 'Sakina Adhan Test',
        body: body,
        notificationDetails: _detailsForMode(
          mode: PrayerAlertMode.adhan,
          muezzin: muezzin,
          body: body,
        ),
      );
    } catch (_) {}
  }
}
