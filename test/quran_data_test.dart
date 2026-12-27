import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/core/utils/arabic_utils.dart';
import 'package:sakina/data/models/quran_models.dart';
import 'package:sakina/data/repositories/quran_repository.dart';

void main() {
  late QuranRepository repo;

  setUpAll(() {
    final file = File('assets/data/quran_uthmani.json');
    expect(file.existsSync(), isTrue, reason: 'Bundled Quran dataset must exist');
    final decoded = file.readAsStringSync();
    expect(decoded.contains('\ufeff'), isFalse, reason: 'No BOM allowed');
    repo = QuranRepository()..loadFromJsonString(decoded);
  });

  test('contains all 114 surahs and 6,236 verified ayahs', () {
    expect(repo.surahs.length, 114);
    final total = repo.surahs.fold<int>(0, (sum, s) => sum + s.ayahs.length);
    expect(total, 6236);
  });

  test('indexes all 604 Madinah Mushaf pages cleanly', () {
    expect(repo.totalPages, 604);
    for (int p = 1; p <= 604; p++) {
      expect(repo.ayahsOnPage(p), isNotEmpty, reason: 'Page $p must not be empty');
    }
    expect(repo.ayahsOnPage(1).first.surah.number, 1);
    expect(repo.ayahsOnPage(604).last.surah.number, 114);
  });

  test('all 16 verified Qari voices produce valid HTTPS audio URLs', () {
    expect(QariVoice.available.length, 16);
    for (final qari in QariVoice.available) {
      final u1 = qari.audioUrlFor(1, 1, 1);
      final u2 = qari.audioUrlFor(13, 28, 1735);
      final s1 = qari.surahAudioUrlFor(1);
      final s114 = qari.surahAudioUrlFor(114);
      expect(u1.startsWith('https://'), isTrue, reason: qari.id);
      expect(u1.endsWith('.mp3'), isTrue, reason: qari.id);
      expect(u2.startsWith('https://'), isTrue, reason: qari.id);
      expect(u2.endsWith('.mp3'), isTrue, reason: qari.id);
      expect(s1.startsWith('https://'), isTrue, reason: '${qari.id} surah 1');
      expect(s1.endsWith('/001.mp3'), isTrue, reason: '${qari.id} surah 1');
      expect(s114.startsWith('https://'), isTrue, reason: '${qari.id} surah 114');
      expect(s114.endsWith('/114.mp3'), isTrue, reason: '${qari.id} surah 114');
    }
  });

  test('verifies Basmalah handling and Surah Ar-Ra\'d 13:28 verbatim', () {
    final fatiha = repo.surahByNumber(1)!;
    final baqarah = repo.surahByNumber(2)!;
    final tawbah = repo.surahByNumber(9)!;
    final rad = repo.surahByNumber(13)!;

    expect(fatiha.showBasmalahHeader, isFalse);
    expect(baqarah.showBasmalahHeader, isTrue);
    expect(tawbah.showBasmalahHeader, isFalse);
    expect(baqarah.ayahs.first.text.contains('بِسْمِ'), isFalse);

    final ayah28 = rad.ayahs[27];
    expect(ayah28.numberInSurah, 28);
    expect(
      ayah28.normalizedText.contains(ArabicUtils.normalizeArabic('تطمئن القلوب')),
      isTrue,
    );
  });

  test('supports diacritic-insensitive Arabic search for surahs and ayahs', () {
    final surahHits = repo.searchSurahs('الفاتحه');
    expect(surahHits.any((s) => s.number == 1), isTrue);

    final ayahHits = repo.searchAyahs('بذكر الله تطمئن');
    expect(ayahHits.any((r) => r.surah.number == 13 && r.ayah.numberInSurah == 28), isTrue);
  });
}
