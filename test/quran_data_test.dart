import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/core/utils/arabic_utils.dart';
import 'package:sakina/data/models/quran_models.dart';
import 'package:sakina/data/repositories/mood_remedy_repository.dart';
import 'package:sakina/data/repositories/quran_repository.dart';
import 'package:sakina/data/repositories/ruqyah_repository.dart';

void main() {
  late QuranRepository repo;

  setUpAll(() {
    final file = File('assets/data/quran_uthmani.json');
    expect(file.existsSync(), isTrue, reason: 'Bundled Quran dataset must exist');
    final decoded = file.readAsStringSync();
    expect(decoded.contains('\ufeff'), isFalse, reason: 'No BOM allowed');
    repo = QuranRepository()..loadFromJsonString(decoded);
  });

  test('bundles official King Fahd Complex UthmanicHafs TTF font', () {
    final fontFile = File('assets/fonts/UthmanicHafs1Ver18.ttf');
    expect(fontFile.existsSync(), isTrue);
    expect(fontFile.lengthSync(), greaterThan(100 * 1024));
  });

  test('contains all 114 surahs and 6,236 verified ayahs with clean formatting', () {
    expect(repo.surahs.length, 114);
    var total = 0;
    for (final s in repo.surahs) {
      for (final a in s.ayahs) {
        total++;
        expect(a.text, isNotEmpty, reason: '${s.number}:${a.numberInSurah}');
        expect(
          a.text,
          a.text.trim(),
          reason: 'Trimmed whitespace check failed at ${s.number}:${a.numberInSurah}',
        );
        expect(
          a.text.contains('  '),
          isFalse,
          reason: 'Double space found at ${s.number}:${a.numberInSurah}',
        );
        if (a.numberInSurah == 1 && s.number != 1 && s.number != 9) {
          expect(
            a.text.startsWith('بِسْمِ') || a.text.startsWith('بِّسْمِ'),
            isFalse,
            reason: 'Basmalah leak inside Ayah 1 of Surah ${s.number}',
          );
        }
      }
    }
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

  test('matches exact verbatim KFGQPC Uthmani text on audited critical verses', () {
    expect(
      repo.ayahByRef(1, 1)!.text,
      'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ',
    );
    final yusuf39 = repo.ayahByRef(12, 39)!.text;
    expect(yusuf39.contains('يَـٰصَـٰحِبَىِ'), isTrue);
    expect(yusuf39.contains('يَٰصَىٰحِبَىِ'), isFalse);
    final yusuf41 = repo.ayahByRef(12, 41)!.text;
    expect(yusuf41.contains('يَـٰصَـٰحِبَىِ'), isTrue);
    expect(yusuf41.contains('يَٰصَىٰحِبَىِ'), isFalse);

    expect(repo.ayahByRef(95, 1)!.text, 'وَٱلتِّينِ وَٱلزَّيْتُونِ');
    expect(
      repo.ayahByRef(97, 1)!.text,
      'إِنَّآ أَنزَلْنَـٰهُ فِى لَيْلَةِ ٱلْقَدْرِ',
    );
    expect(
      repo.ayahByRef(2, 255)!.text.startsWith('ٱللَّهُ لَآ إِلَـٰهَ إِلَّا هُوَ'),
      isTrue,
    );
    expect(repo.ayahByRef(112, 1)!.text, 'قُلْ هُوَ ٱللَّهُ أَحَدٌ');
  });

  test('every Quranic Ruqyah item and Mood remedy ayah matches KFGQPC verbatim', () {
    String joinAyahs(int surah, int from, int to) => List.generate(
          to - from + 1,
          (i) => repo.ayahByRef(surah, from + i)!.text,
        ).join(' ۝ ');

    final ruqyahExpected = <String, String>{
      'ruqyah_fatihah': joinAyahs(1, 1, 7),
      'ruqyah_kursi': repo.ayahByRef(2, 255)!.text,
      'ruqyah_baqarah_end': joinAyahs(2, 285, 286),
      'ruqyah_ikhlas': '${repo.ayahByRef(1, 1)!.text} ۝ ${joinAyahs(112, 1, 4)}',
      'ruqyah_falaq': '${repo.ayahByRef(1, 1)!.text} ۝ ${joinAyahs(113, 1, 5)}',
      'ruqyah_nas': '${repo.ayahByRef(1, 1)!.text} ۝ ${joinAyahs(114, 1, 6)}',
    };
    for (final item in RuqyahRepository.quranic) {
      expect(
        item.arabicText,
        ruqyahExpected[item.id],
        reason: 'Ruqyah mismatch for ${item.id}',
      );
    }

    final moodSources = <String, String>{
      'anxiety': repo.ayahByRef(13, 28)!.text,
      'sadness': joinAyahs(94, 5, 6),
      'gratitude': repo.ayahByRef(14, 7)!.text,
      'fatigue': repo.ayahByRef(2, 286)!.text,
      'fear': repo.ayahByRef(9, 51)!.text,
      'confusion': joinAyahs(20, 25, 28),
      'repentance': repo.ayahByRef(39, 53)!.text,
      'rizq': joinAyahs(65, 2, 3),
    };
    for (final r in MoodRemedyRepository.all) {
      final source = moodSources[r.id]!;
      expect(
        source.contains(r.ayahAr),
        isTrue,
        reason: 'Mood remedy ${r.id} ayahAr is not an exact KFGQPC substring',
      );
    }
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
