import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/models/prayer_models.dart';
import 'package:sakina/services/notification_service.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;

void main() {
  setUpAll(() {
    tz_data.initializeTimeZones();
  });

  test('android res/raw/keep.xml preserves all adhan_* raw audio resources', () {
    final keepFile = File('android/app/src/main/res/raw/keep.xml');
    expect(keepFile.existsSync(), isTrue);
    final content = keepFile.readAsStringSync();
    expect(content, contains('@raw/adhan_*'));
  });

  test('Adhan and Takbeer notification channels are bumped to v3', () {
    final makkah = MuezzinVoice.byId(MuezzinVoice.defaultMainId);
    expect(
      NotificationService.adhanChannelId(makkah),
      startsWith('sakina_adhan_v3_'),
    );
    expect(NotificationService.channelTakbeer, 'sakina_takbeer_v3');
    expect(NotificationService.channelAthkarHourly, 'sakina_athkar_hourly_v1');
  });

  test('hourlyAthkarMessages contains 24 non-empty bilingual authentic Athkar', () {
    expect(NotificationService.hourlyAthkarMessages.length, 24);
    for (final msg in NotificationService.hourlyAthkarMessages) {
      expect(msg.ar.trim(), isNotEmpty);
      expect(msg.en.trim(), isNotEmpty);
    }
  });

  test('resolveLocalLocationName maps UTC+3 to Asia/Riyadh and UTC+4 to Asia/Dubai', () {
    final now = DateTime.utc(2026, 12, 27, 12, 0);
    expect(
      NotificationService.resolveLocalLocationName(const Duration(hours: 3), now),
      'Asia/Riyadh',
    );
    expect(
      NotificationService.resolveLocalLocationName(const Duration(hours: 4), now),
      'Asia/Dubai',
    );
    expect(
      NotificationService.resolveLocalLocationName(const Duration(hours: 2), now),
      'Africa/Cairo',
    );
  });
}
