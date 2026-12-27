import 'dart:convert';

import 'package:flutter/services.dart';

import '../../core/utils/arabic_utils.dart';
import '../models/quran_models.dart';

class MushafPageAyah {
  final Surah surah;
  final Ayah ayah;

  const MushafPageAyah({required this.surah, required this.ayah});
}

/// Offline-first repository backed by verified King Fahd Complex / Tanzil.net datasets.
class QuranRepository {
  List<Surah>? _surahs;
  Map<int, List<MushafPageAyah>>? _pageIndex;
  List<List<String>>? _tafsir;
  List<List<String>>? _translation;

  bool get isLoaded => _surahs != null;
  int get totalPages => 604;

  void _buildPageIndex() {
    final map = <int, List<MushafPageAyah>>{};
    for (final surah in _surahs ?? const <Surah>[]) {
      for (final ayah in surah.ayahs) {
        map.putIfAbsent(ayah.page, () => []).add(
              MushafPageAyah(surah: surah, ayah: ayah),
            );
      }
    }
    _pageIndex = map;
  }

  List<MushafPageAyah> ayahsOnPage(int page) {
    if (_pageIndex == null && _surahs != null) _buildPageIndex();
    return _pageIndex?[page] ?? const [];
  }

  int pageForSurah(int surahNumber) {
    final s = surahByNumber(surahNumber);
    if (s == null || s.ayahs.isEmpty) return 1;
    return s.ayahs.first.page;
  }

  int pageForAyah(int surahNumber, int ayahNumber) {
    final a = ayahByRef(surahNumber, ayahNumber);
    return a?.page ?? pageForSurah(surahNumber);
  }

  Future<List<Surah>> loadQuran() async {
    if (_surahs != null) return _surahs!;
    final decoded = await rootBundle.loadString('assets/data/quran_uthmani.json');
    final list = jsonDecode(decoded) as List<dynamic>;
    _surahs = list
        .map((e) => Surah.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    _buildPageIndex();
    return _surahs!;
  }

  /// Exposed for unit tests that read the asset bytes directly from disk.
  void loadFromJsonString(String jsonStr) {
    final list = jsonDecode(jsonStr) as List<dynamic>;
    _surahs = list
        .map((e) => Surah.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    _buildPageIndex();
  }

  List<Surah> get surahs => _surahs ?? const [];

  Surah? surahByNumber(int number) {
    final list = _surahs;
    if (list == null || number < 1 || number > list.length) return null;
    return list[number - 1];
  }

  Ayah? ayahByRef(int surahNumber, int ayahNumber) {
    final surah = surahByNumber(surahNumber);
    if (surah == null || ayahNumber < 1 || ayahNumber > surah.ayahs.length) {
      return null;
    }
    return surah.ayahs[ayahNumber - 1];
  }

  Future<List<List<String>>> loadTafsir() async {
    if (_tafsir != null) return _tafsir!;
    _tafsir = await _loadTextEdition('assets/data/tafsir_muyassar.json');
    return _tafsir!;
  }

  Future<List<List<String>>> loadTranslation() async {
    if (_translation != null) return _translation!;
    _translation = await _loadTextEdition('assets/data/translation_en_sahih.json');
    return _translation!;
  }

  Future<List<List<String>>> _loadTextEdition(String assetPath) async {
    final decoded = await rootBundle.loadString(assetPath);
    final list = jsonDecode(decoded) as List<dynamic>;
    return list
        .map((entry) => ((entry as Map<String, dynamic>)['a'] as List<dynamic>)
            .map((e) => e as String)
            .toList(growable: false))
        .toList(growable: false);
  }

  String? tafsirFor(int surahNumber, int ayahNumber) {
    final data = _tafsir;
    if (data == null || surahNumber < 1 || surahNumber > data.length) return null;
    final ayahs = data[surahNumber - 1];
    if (ayahNumber < 1 || ayahNumber > ayahs.length) return null;
    return ayahs[ayahNumber - 1];
  }

  String? translationFor(int surahNumber, int ayahNumber) {
    final data = _translation;
    if (data == null || surahNumber < 1 || surahNumber > data.length) return null;
    final ayahs = data[surahNumber - 1];
    if (ayahNumber < 1 || ayahNumber > ayahs.length) return null;
    return ayahs[ayahNumber - 1];
  }

  List<Surah> searchSurahs(String query) {
    final list = _surahs;
    if (list == null) return const [];
    final q = ArabicUtils.normalizeArabic(query);
    if (q.isEmpty) return list;

    return list.where((s) {
      if (s.normalizedName.contains(q)) return true;
      if (s.englishName.toLowerCase().contains(q)) return true;
      if (s.englishTranslation.toLowerCase().contains(q)) return true;
      if (s.number.toString() == q) return true;
      return false;
    }).toList(growable: false);
  }

  List<JuzMeta> searchJuz(String query) {
    final q = ArabicUtils.normalizeArabic(query);
    if (q.isEmpty) return JuzMeta.all;
    return JuzMeta.all.where((j) {
      return j.number.toString() == q ||
          ArabicUtils.normalizeArabic(j.arabicName).contains(q) ||
          ArabicUtils.normalizeArabic('الجزء ${j.number}').contains(q);
    }).toList(growable: false);
  }

  List<AyahSearchResult> searchAyahs(String query, {int limit = 40}) {
    final list = _surahs;
    if (list == null) return const [];
    final q = ArabicUtils.normalizeArabic(query);
    if (q.length < 2) return const [];

    final results = <AyahSearchResult>[];
    for (final surah in list) {
      for (final ayah in surah.ayahs) {
        if (ayah.normalizedText.contains(q)) {
          results.add(AyahSearchResult(surah: surah, ayah: ayah));
          if (results.length >= limit) return results;
        }
      }
    }
    return results;
  }
}
