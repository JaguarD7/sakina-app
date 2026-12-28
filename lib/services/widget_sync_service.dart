import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/utils/arabic_utils.dart';
import '../data/models/prayer_models.dart';
import '../data/models/quran_models.dart';
import '../data/repositories/hadith_repository.dart';
import 'home_widget_bridge.dart';

/// Synchronizes Flutter app state with all 6 native Android Home & Lock-Screen Widgets
/// plus the persistent live-countdown Lock-Screen Prayer Bar:
/// 1. `NextPrayerWidgetProvider` (4x2)
/// 2. `DailyAyahWidgetProvider` (4x1)
/// 3. `AthkarProgressWidgetProvider` (2x2)
/// 4. `CompactPrayerCountdownWidgetProvider` (3x1, live Chronometer)
/// 5. `AllPrayersScheduleWidgetProvider` (4x2, all 5 prayers + live Chronometer)
/// 6. `DailyHadithWidgetProvider` (4x2, verified Prophetic Hadith)
class WidgetSyncService {
  static const String nextPrayerProvider = 'NextPrayerWidgetProvider';
  static const String dailyAyahProvider = 'DailyAyahWidgetProvider';
  static const String athkarProvider = 'AthkarProgressWidgetProvider';
  static const String compactPrayerProvider = 'CompactPrayerCountdownWidgetProvider';
  static const String allPrayersProvider = 'AllPrayersScheduleWidgetProvider';
  static const String dailyHadithProvider = 'DailyHadithWidgetProvider';

  static const MethodChannel _lockScreenChannel =
      MethodChannel('com.sakina.app.sakina/lockscreen_widget');

  Future<void> syncNextPrayer({
    required DayPrayerSchedule schedule,
    required String hijriDate,
    required String gregorianDate,
    required String cityName,
    required bool isArabic,
    bool lockScreenWidgetEnabled = true,
  }) async {
    if (kIsWeb) return;
    try {
      final now = DateTime.now();
      final next = schedule.nextPrayerFrom(now);
      final prev = schedule.previousPrayerTimeFrom(now);
      final remaining = next.time.difference(now);
      final progress = (schedule.progressToNext(now) * 100).round().clamp(0, 100);

      final countdownText = isArabic
          ? 'باقي ${ArabicUtils.formatRemainingDuration(remaining, isArabic: true)} على صلاة ${next.name.label(isArabic: true)}'
          : '${next.name.label(isArabic: false)} in ${ArabicUtils.formatRemainingDuration(remaining, isArabic: false)}';

      final obligatory = schedule.entries
          .where((e) => e.name.isObligatory)
          .toList(growable: false);
      final nextIndex = obligatory.indexWhere((e) => e.name == next.name);
      final epochsCsv = obligatory
          .map((e) => '${e.name.label(isArabic: true)}|${e.time.millisecondsSinceEpoch}')
          .join(',');

      final nextPrayerName = next.name.label(isArabic: isArabic);
      final nextPrayerTime = ArabicUtils.formatTime(next.time, isArabic: isArabic);
      final nextPrayerEpochMs = next.time.millisecondsSinceEpoch;
      final prevPrayerEpochMs = prev.millisecondsSinceEpoch;
      final safeNextIndex = nextIndex >= 0 ? nextIndex : 0;
      final fajrTime = ArabicUtils.formatTime(schedule.timeFor(PrayerName.fajr), isArabic: isArabic);
      final dhuhrTime = ArabicUtils.formatTime(schedule.timeFor(PrayerName.dhuhr), isArabic: isArabic);
      final asrTime = ArabicUtils.formatTime(schedule.timeFor(PrayerName.asr), isArabic: isArabic);
      final maghribTime = ArabicUtils.formatTime(schedule.timeFor(PrayerName.maghrib), isArabic: isArabic);
      final ishaTime = ArabicUtils.formatTime(schedule.timeFor(PrayerName.isha), isArabic: isArabic);

      await Future.wait([
        HomeWidgetBridge.saveWidgetData<String>('hijri_date', hijriDate),
        HomeWidgetBridge.saveWidgetData<String>('gregorian_date', gregorianDate),
        HomeWidgetBridge.saveWidgetData<String>('city_name', cityName),
        HomeWidgetBridge.saveWidgetData<String>('next_prayer_name', nextPrayerName),
        HomeWidgetBridge.saveWidgetData<String>('next_prayer_time', nextPrayerTime),
        HomeWidgetBridge.saveWidgetData<int>('next_prayer_epoch_ms', nextPrayerEpochMs),
        HomeWidgetBridge.saveWidgetData<int>('prev_prayer_epoch_ms', prevPrayerEpochMs),
        HomeWidgetBridge.saveWidgetData<String>('countdown_text', countdownText),
        HomeWidgetBridge.saveWidgetData<int>('prayer_progress', progress),
        HomeWidgetBridge.saveWidgetData<int>('next_prayer_index', safeNextIndex),
        HomeWidgetBridge.saveWidgetData<String>('prayer_epochs_csv', epochsCsv),
        HomeWidgetBridge.saveWidgetData<String>('fajr_time', fajrTime),
        HomeWidgetBridge.saveWidgetData<String>('dhuhr_time', dhuhrTime),
        HomeWidgetBridge.saveWidgetData<String>('asr_time', asrTime),
        HomeWidgetBridge.saveWidgetData<String>('maghrib_time', maghribTime),
        HomeWidgetBridge.saveWidgetData<String>('isha_time', ishaTime),
        HomeWidgetBridge.saveWidgetData<bool>(
          'lock_screen_prayer_enabled',
          lockScreenWidgetEnabled,
        ),
      ]);

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        try {
          await _lockScreenChannel.invokeMethod<bool>(
            'saveSnapshot',
            <String, dynamic>{
              'hijri_date': hijriDate,
              'gregorian_date': gregorianDate,
              'city_name': cityName,
              'next_prayer_name': nextPrayerName,
              'next_prayer_time': nextPrayerTime,
              'next_prayer_epoch_ms': nextPrayerEpochMs,
              'prev_prayer_epoch_ms': prevPrayerEpochMs,
              'countdown_text': countdownText,
              'prayer_progress': progress,
              'next_prayer_index': safeNextIndex,
              'prayer_epochs_csv': epochsCsv,
              'fajr_time': fajrTime,
              'dhuhr_time': dhuhrTime,
              'asr_time': asrTime,
              'maghrib_time': maghribTime,
              'isha_time': ishaTime,
              'lock_screen_prayer_enabled': lockScreenWidgetEnabled,
            },
          );
        } catch (_) {}
      }

      await Future.wait([
        HomeWidgetBridge.updateWidget(
          androidName: 'widgets.$nextPrayerProvider',
          qualifiedAndroidName: 'com.sakina.app.sakina.widgets.$nextPrayerProvider',
          iOSName: 'SakinaNextPrayerWidget',
        ),
        HomeWidgetBridge.updateWidget(
          androidName: 'widgets.$compactPrayerProvider',
          qualifiedAndroidName: 'com.sakina.app.sakina.widgets.$compactPrayerProvider',
          iOSName: 'SakinaNextPrayerWidget',
        ),
        HomeWidgetBridge.updateWidget(
          androidName: 'widgets.$allPrayersProvider',
          qualifiedAndroidName: 'com.sakina.app.sakina.widgets.$allPrayersProvider',
          iOSName: 'SakinaAllPrayersWidget',
        ),
      ]);

      if (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS) {
        try {
          await _lockScreenChannel.invokeMethod<bool>(
            lockScreenWidgetEnabled ? 'refresh' : 'cancel',
          );
        } catch (_) {}
      }
    } catch (_) {}
  }

  Future<void> setLockScreenPrayerWidget(bool enabled) async {
    if (kIsWeb) return;
    try {
      await HomeWidgetBridge.saveWidgetData<bool>(
        'lock_screen_prayer_enabled',
        enabled,
      );
      if (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS) {
        await _lockScreenChannel.invokeMethod<bool>(
          enabled ? 'refresh' : 'cancel',
        );
      }
    } catch (_) {}
  }

  Future<void> syncDailyAyah(DailyAyahData data, {required bool isArabic}) async {
    if (kIsWeb) return;
    try {
      final ref = isArabic
          ? '${data.surah.cleanArabicName} • آية ${ArabicUtils.formatInt(data.ayah.numberInSurah)}'
          : '${data.surah.englishName} • ${data.surah.number}:${data.ayah.numberInSurah}';

      await Future.wait([
        HomeWidgetBridge.saveWidgetData<String>('daily_ayah_text', data.ayah.text),
        HomeWidgetBridge.saveWidgetData<String>('daily_ayah_ref', ref),
        HomeWidgetBridge.saveWidgetData<int>('daily_ayah_surah', data.surah.number),
        HomeWidgetBridge.saveWidgetData<int>('daily_ayah_number', data.ayah.numberInSurah),
      ]);

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        try {
          await _lockScreenChannel.invokeMethod<bool>(
            'saveSnapshot',
            <String, dynamic>{
              'daily_ayah_text': data.ayah.text,
              'daily_ayah_ref': ref,
              'daily_ayah_surah': data.surah.number,
              'daily_ayah_number': data.ayah.numberInSurah,
            },
          );
        } catch (_) {}
      }

      await HomeWidgetBridge.updateWidget(
        androidName: 'widgets.$dailyAyahProvider',
        qualifiedAndroidName: 'com.sakina.app.sakina.widgets.$dailyAyahProvider',
        iOSName: 'SakinaDailyReminderWidget',
      );
    } catch (_) {}
  }

  Future<void> syncDailyHadith(HadithItem hadith, {required bool isArabic}) async {
    if (kIsWeb) return;
    try {
      final text = isArabic ? '«${hadith.arabicText}»' : '"${hadith.englishText}"';
      final source = isArabic ? hadith.sourceAr : hadith.sourceEn;

      await Future.wait([
        HomeWidgetBridge.saveWidgetData<String>('daily_hadith_text', text),
        HomeWidgetBridge.saveWidgetData<String>('daily_hadith_source', source),
      ]);

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        try {
          await _lockScreenChannel.invokeMethod<bool>(
            'saveSnapshot',
            <String, dynamic>{
              'daily_hadith_text': text,
              'daily_hadith_source': source,
            },
          );
        } catch (_) {}
      }

      await HomeWidgetBridge.updateWidget(
        androidName: 'widgets.$dailyHadithProvider',
        qualifiedAndroidName: 'com.sakina.app.sakina.widgets.$dailyHadithProvider',
        iOSName: 'SakinaDailyReminderWidget',
      );
    } catch (_) {}
  }

  Future<void> syncAthkarProgress({
    required String title,
    required int percent,
    required String summary,
    required int tasbihCount,
    required int tasbihTarget,
    required String tasbihPhrase,
  }) async {
    if (kIsWeb) return;
    try {
      await Future.wait([
        HomeWidgetBridge.saveWidgetData<String>('athkar_title', title),
        HomeWidgetBridge.saveWidgetData<int>('athkar_percent', percent.clamp(0, 100)),
        HomeWidgetBridge.saveWidgetData<String>('athkar_summary', summary),
        HomeWidgetBridge.saveWidgetData<int>('tasbih_count', tasbihCount),
        HomeWidgetBridge.saveWidgetData<int>('tasbih_target', tasbihTarget),
        HomeWidgetBridge.saveWidgetData<String>('tasbih_phrase', tasbihPhrase),
      ]);

      await HomeWidgetBridge.updateWidget(
        androidName: 'widgets.$athkarProvider',
        qualifiedAndroidName: 'com.sakina.app.sakina.widgets.$athkarProvider',
      );
    } catch (_) {}
  }

  Future<int?> readWidgetTasbihCount() async {
    if (kIsWeb) return null;
    try {
      return await HomeWidgetBridge.getWidgetData<int>('tasbih_count');
    } catch (_) {
      return null;
    }
  }
}
