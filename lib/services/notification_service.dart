import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../data/models/prayer_models.dart';

/// Manages local prayer alerts & notification channels via `flutter_local_notifications`.
class NotificationService {
  static const String channelAdhan = 'sakina_adhan';
  static const String channelTakbeer = 'sakina_takbeer';
  static const String channelAlert = 'sakina_alert';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized || kIsWeb) return;
    try {
      tz_data.initializeTimeZones();
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      await _plugin.initialize(
        settings: const InitializationSettings(android: androidInit),
      );

      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        await android.createNotificationChannel(
          const AndroidNotificationChannel(
            channelAdhan,
            'تنبيهات الأذان',
            description: 'إشعارات دخول وقت الصلاة بصوت الأذان',
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
          ),
        );
        await android.createNotificationChannel(
          const AndroidNotificationChannel(
            channelTakbeer,
            'تكبير الصلاة',
            description: 'تنبيهات مختصرة لدخول وقت الصلاة',
            importance: Importance.high,
            playSound: true,
            enableVibration: true,
          ),
        );
        await android.createNotificationChannel(
          const AndroidNotificationChannel(
            channelAlert,
            'إشعارات الصلاة',
            description: 'تذكير هادئ بمواعيد الصلوات',
            importance: Importance.defaultImportance,
          ),
        );
      }
      _initialized = true;
    } catch (_) {
      // Safe no-op in unit/widget tests or unsupported hosts.
    }
  }

  Future<void> requestPermissions() async {
    if (kIsWeb) return;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.requestNotificationsPermission();
      await android?.requestExactAlarmsPermission();
    } catch (_) {}
  }

  Future<void> schedulePrayerAlerts({
    required DayPrayerSchedule schedule,
    required Map<PrayerName, PrayerAlertMode> modes,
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

        final channelId = switch (mode) {
          PrayerAlertMode.adhan => channelAdhan,
          PrayerAlertMode.takbeer => channelTakbeer,
          PrayerAlertMode.notification => channelAlert,
          PrayerAlertMode.silent => channelAlert,
        };

        final title = isArabic
            ? 'حان الآن موعد صلاة ${entry.name.label(isArabic: true)}'
            : 'Time for ${entry.name.label(isArabic: false)} Prayer';
        final body = isArabic
            ? 'أقم صلاتك تنعم بالسكينة والطمأنينة'
            : 'Establish your prayer and find peace in remembrance of Allah';

        final details = NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            mode.label(isArabic: true),
            channelDescription: body,
            importance: mode == PrayerAlertMode.adhan
                ? Importance.max
                : Importance.high,
            priority: mode == PrayerAlertMode.adhan
                ? Priority.max
                : Priority.high,
            playSound: true,
            enableVibration: true,
          ),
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

  Future<void> showTestAlert({required bool isArabic}) async {
    if (!_initialized) {
      await init();
    }
    if (!_initialized || kIsWeb) return;
    try {
      await requestPermissions();
      await _plugin.show(
        id: 999,
        title: isArabic ? 'تنبيه تجريبي من سَكِينَة' : 'Sakina Test Alert',
        body: isArabic
            ? 'أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ • الإشعارات تعمل بنجاح'
            : 'Prayer notifications are configured and working beautifully.',
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            channelAdhan,
            'تنبيهات الأذان',
            importance: Importance.max,
            priority: Priority.max,
            playSound: true,
            enableVibration: true,
          ),
        ),
      );
    } catch (_) {}
  }
}
