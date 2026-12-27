import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/models/prayer_models.dart';
import 'package:sakina/data/models/quran_models.dart';

void main() {
  group('MuezzinVoice catalog', () {
    test('contains 20 unique voices across all 4 categories with valid URLs', () {
      expect(MuezzinVoice.available.length, 20);

      final ids = MuezzinVoice.available.map((m) => m.id).toSet();
      expect(ids.length, MuezzinVoice.available.length);

      for (final category in MuezzinCategory.values) {
        final inCat = MuezzinVoice.byCategory(category);
        expect(inCat, isNotEmpty, reason: 'Category $category must not be empty');
      }

      for (final m in MuezzinVoice.available) {
        expect(m.audioUrl.startsWith('https://'), isTrue, reason: m.id);
        expect(m.audioUrl.endsWith('.mp3'), isTrue, reason: m.id);
        expect(m.androidRawResource, 'adhan_${m.id}');
        expect(m.iosSoundFile, 'adhan_${m.id}.caf');
      }

      expect(MuezzinVoice.byId('makkah_ali_mulla').id, 'makkah_ali_mulla');
      expect(MuezzinVoice.byId('fajr_makkah').isFajrSpecial, isTrue);
    });

    test('bundled offline Android MP3 and iOS CAF files exist for every Muezzin + Takbeer', () {
      for (final m in MuezzinVoice.available) {
        final androidFile =
            File('android/app/src/main/res/raw/${m.androidRawResource}.mp3');
        final iosFile = File('ios/Runner/Sounds/${m.iosSoundFile}');
        expect(androidFile.existsSync(), isTrue,
            reason: 'Missing Android raw sound: ${androidFile.path}');
        expect(androidFile.lengthSync(), greaterThan(10000),
            reason: 'Android raw sound too small: ${androidFile.path}');
        expect(iosFile.existsSync(), isTrue,
            reason: 'Missing iOS sound: ${iosFile.path}');
        expect(iosFile.lengthSync(), greaterThan(10000),
            reason: 'iOS sound too small: ${iosFile.path}');
      }

      final takbeerAndroid = File(
          'android/app/src/main/res/raw/${MuezzinVoice.takbeerRawResource}.mp3');
      final takbeerIos =
          File('ios/Runner/Sounds/${MuezzinVoice.takbeerIosSoundFile}');
      expect(takbeerAndroid.existsSync(), isTrue);
      expect(takbeerAndroid.lengthSync(), greaterThan(5000));
      expect(takbeerIos.existsSync(), isTrue);
      expect(takbeerIos.lengthSync(), greaterThan(5000));
    });
  });

  group('QariVoice catalog', () {
    test('contains 16 unique reciters organized cleanly into 3 categories', () {
      expect(QariVoice.available.length, 16);

      final ids = QariVoice.available.map((q) => q.id).toSet();
      expect(ids.length, 16);

      for (final category in QariCategory.values) {
        final list = QariVoice.byCategory(category);
        expect(list, isNotEmpty, reason: 'Category $category must not be empty');
      }

      expect(QariVoice.byCategory(QariCategory.haramain).length, 6);
      expect(QariVoice.byCategory(QariCategory.gulf).length, 6);
      expect(QariVoice.byCategory(QariCategory.egypt).length, 4);

      for (final q in QariVoice.available) {
        final url = q.surahAudioUrlFor(1);
        expect(url.startsWith('https://'), isTrue);
        expect(url.endsWith('/001.mp3'), isTrue);
      }

      expect(QariVoice.byId(QariVoice.defaultId).id, QariVoice.defaultId);
    });
  });
}
