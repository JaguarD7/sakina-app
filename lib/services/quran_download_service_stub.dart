import '../data/models/quran_models.dart';

/// Web stub implementation — offline Surah file downloads are supported on mobile only.
class QuranDownloadService {
  bool get isSupported => false;

  Future<String?> localPathFor(String qariId, int surahNumber) async => null;

  Future<bool> isDownloaded(String qariId, int surahNumber) async => false;

  Future<Set<int>> listDownloadedForQari(String qariId) async => <int>{};

  Future<String?> downloadSurah(
    QariVoice qari,
    int surahNumber, {
    void Function(double progress)? onProgress,
  }) async =>
      null;

  Future<void> deleteSurah(String qariId, int surahNumber) async {}

  Future<int> totalBytesForQari(String qariId) async => 0;
}
