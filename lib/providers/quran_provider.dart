import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../data/models/quran_models.dart';
import '../data/repositories/quran_repository.dart';
import '../services/storage_service.dart';
import '../services/widget_sync_service.dart';
import 'settings_provider.dart';

class QuranProvider extends ChangeNotifier {
  final QuranRepository _repository;
  final StorageService _storage;
  final WidgetSyncService _widgetSyncService;
  final SettingsProvider _settings;

  final AudioPlayer _audioPlayer = AudioPlayer();
  StreamSubscription<PlayerState>? _playerSub;
  StreamSubscription<int?>? _indexSub;

  bool _isLoading = true;
  String? _loadError;
  bool _tafsirLoaded = false;
  bool _translationLoaded = false;

  final Map<String, QuranBookmark> _bookmarks = {};
  int _lastReadSurah = 1;
  int _lastReadAyah = 1;

  Surah? _playlistSurah;
  String? _playingQariId;
  int? _playingSurah;
  int? _playingAyah;
  int? _playingGlobalAyah;
  int _playSessionId = 0;
  bool _isAudioPlaying = false;
  bool _isAudioLoading = false;
  bool _continuousPlayback = false;
  bool _advancingSurah = false;
  String? _audioError;

  QuranProvider({
    required this._repository,
    required this._storage,
    required this._widgetSyncService,
    required this._settings,
  }) {
    _loadBookmarksAndLastRead();
    _initAudioListeners();
    unawaited(initialize());
  }

  bool get isLoading => _isLoading;
  String? get loadError => _loadError;
  bool get tafsirLoaded => _tafsirLoaded;
  bool get translationLoaded => _translationLoaded;
  List<Surah> get surahs => _repository.surahs;
  List<QuranBookmark> get bookmarks {
    final list = _bookmarks.values.toList();
    list.sort((a, b) => b.savedAt.compareTo(a.savedAt));
    return list;
  }

  int get lastReadSurah => _lastReadSurah;
  int get lastReadAyah => _lastReadAyah;
  int? get playingSurah => _playingSurah;
  int? get playingAyah => _playingAyah;
  bool get isAudioPlaying => _isAudioPlaying;
  bool get isAudioLoading => _isAudioLoading;
  String? get audioError => _audioError;

  Surah? surahByNumber(int n) => _repository.surahByNumber(n);
  int get totalPages => _repository.totalPages;
  List<MushafPageAyah> ayahsOnPage(int page) => _repository.ayahsOnPage(page);
  int pageForSurah(int surahNumber) => _repository.pageForSurah(surahNumber);
  int pageForAyah(int surahNumber, int ayahNumber) =>
      _repository.pageForAyah(surahNumber, ayahNumber);
  int? get playingPage => (_playingSurah != null && _playingAyah != null)
      ? _repository.pageForAyah(_playingSurah!, _playingAyah!)
      : null;

  DailyAyahData? get dailyAyah {
    if (!_repository.isLoaded) return null;
    final ref = DailyAyahRef.forDate(DateTime.now());
    final surah = _repository.surahByNumber(ref.surah);
    final ayah = _repository.ayahByRef(ref.surah, ref.ayah);
    if (surah == null || ayah == null) return null;
    return DailyAyahData(
      surah: surah,
      ayah: ayah,
      translation: _repository.translationFor(ref.surah, ref.ayah),
    );
  }

  Future<void> initialize() async {
    try {
      await _repository.loadQuran();
      _isLoading = false;
      _loadError = null;
      notifyListeners();
      await syncDailyAyahWidget();
    } catch (e) {
      _isLoading = false;
      _loadError = e.toString();
      notifyListeners();
    }
  }

  Future<void> ensureTafsirLoaded() async {
    if (_tafsirLoaded) return;
    await _repository.loadTafsir();
    _tafsirLoaded = true;
    notifyListeners();
  }

  Future<void> ensureTranslationLoaded() async {
    if (_translationLoaded) return;
    await _repository.loadTranslation();
    _translationLoaded = true;
    notifyListeners();
  }

  String? tafsirFor(int surah, int ayah) => _repository.tafsirFor(surah, ayah);
  String? translationFor(int surah, int ayah) =>
      _repository.translationFor(surah, ayah);

  List<Surah> searchSurahs(String q) => _repository.searchSurahs(q);
  List<JuzMeta> searchJuz(String q) => _repository.searchJuz(q);
  List<AyahSearchResult> searchAyahs(String q) => _repository.searchAyahs(q);

  void _loadBookmarksAndLastRead() {
    for (final key in _storage.bookmarksBox.keys) {
      final raw = _storage.bookmarksBox.get(key);
      if (raw == null) continue;
      try {
        final bm = QuranBookmark.fromJson(jsonDecode(raw) as Map<String, dynamic>);
        _bookmarks[bm.id] = bm;
      } catch (_) {}
    }
    _lastReadSurah = _storage.settingsBox.get('lastReadSurah', defaultValue: 1) as int;
    _lastReadAyah = _storage.settingsBox.get('lastReadAyah', defaultValue: 1) as int;
  }

  bool isBookmarked(int surahNumber, int ayahNumber) =>
      _bookmarks.containsKey('$surahNumber:$ayahNumber');

  Future<void> toggleBookmark(Surah surah, Ayah ayah) async {
    final id = '${surah.number}:${ayah.numberInSurah}';
    if (_bookmarks.containsKey(id)) {
      _bookmarks.remove(id);
      await _storage.bookmarksBox.delete(id);
    } else {
      final bm = QuranBookmark(
        surahNumber: surah.number,
        ayahNumber: ayah.numberInSurah,
        surahName: surah.cleanArabicName,
        preview: ayah.text,
        savedAt: DateTime.now(),
      );
      _bookmarks[id] = bm;
      await _storage.bookmarksBox.put(id, jsonEncode(bm.toJson()));
    }
    notifyListeners();
  }

  Future<void> setLastRead(int surahNumber, int ayahNumber) async {
    _lastReadSurah = surahNumber;
    _lastReadAyah = ayahNumber;
    await Future.wait([
      _storage.settingsBox.put('lastReadSurah', surahNumber),
      _storage.settingsBox.put('lastReadAyah', ayahNumber),
    ]);
    notifyListeners();
  }

  void _initAudioListeners() {
    // Track exact current Ayah inside the gapless Surah playlist
    _indexSub = _audioPlayer.currentIndexStream.listen((idx) {
      final surah = _playlistSurah;
      if (idx == null || surah == null || idx < 0 || idx >= surah.ayahs.length) {
        return;
      }
      final ayah = surah.ayahs[idx];
      if (_playingAyah != ayah.numberInSurah ||
          _playingGlobalAyah != ayah.globalNumber) {
        _playingSurah = surah.number;
        _playingAyah = ayah.numberInSurah;
        _playingGlobalAyah = ayah.globalNumber;
        notifyListeners();
      }
    });

    _playerSub = _audioPlayer.playerStateStream.listen((state) {
      _isAudioPlaying = state.playing;
      _isAudioLoading = state.processingState == ProcessingState.loading ||
          state.processingState == ProcessingState.buffering;

      if (state.processingState == ProcessingState.completed) {
        final surah = _playlistSurah;
        final curIdx = _audioPlayer.currentIndex;
        final atEndOfSurah =
            surah != null && curIdx != null && curIdx >= surah.ayahs.length - 1;

        if (_continuousPlayback &&
            !_advancingSurah &&
            atEndOfSurah &&
            surah.number < 114) {
          final nextSurah = surahByNumber(surah.number + 1);
          if (nextSurah != null && nextSurah.ayahs.isNotEmpty) {
            _advancingSurah = true;
            unawaited(
              playAyah(nextSurah, nextSurah.ayahs.first, continuous: true),
            );
            return;
          }
        }
        _isAudioPlaying = false;
      }
      notifyListeners();
    });
  }

  /// Plays [ayah] inside a gapless native playlist for the full [surah] so
  /// recitation advances cleanly through every Ayah without repeating Bismillah.
  Future<void> playAyah(
    Surah surah,
    Ayah ayah, {
    bool continuous = true,
    bool stopAtSurahEnd = false,
  }) async {
    _audioError = null;
    final currentQari = _settings.qari;

    // Toggle pause ONLY when tapping the exact same Ayah AND exact same Qari
    if (_playingGlobalAyah == ayah.globalNumber &&
        _playingQariId == currentQari.id &&
        _isAudioPlaying) {
      await _audioPlayer.pause();
      notifyListeners();
      return;
    }

    // Resume directly if paused on the exact same Ayah & Qari inside the loaded playlist
    if (_playingGlobalAyah == ayah.globalNumber &&
        _playingQariId == currentQari.id &&
        _playlistSurah?.number == surah.number &&
        !_isAudioPlaying &&
        _audioPlayer.processingState == ProcessingState.ready) {
      unawaited(_audioPlayer.play());
      notifyListeners();
      return;
    }

    final session = ++_playSessionId;
    _advancingSurah = false;
    _continuousPlayback = continuous && !stopAtSurahEnd;
    _playlistSurah = surah;
    _playingQariId = currentQari.id;
    _playingSurah = surah.number;
    _playingAyah = ayah.numberInSurah;
    _playingGlobalAyah = ayah.globalNumber;
    _isAudioLoading = true;
    notifyListeners();

    try {
      await _audioPlayer.stop();
      if (session != _playSessionId) return;

      final sources = surah.ayahs
          .map(
            (a) => AudioSource.uri(
              Uri.parse(
                currentQari.audioUrlFor(
                  surah.number,
                  a.numberInSurah,
                  a.globalNumber,
                ),
              ),
            ),
          )
          .toList(growable: false);

      final startIndex = (ayah.numberInSurah - 1).clamp(0, sources.length - 1);
      await _audioPlayer.setAudioSources(
        sources,
        initialIndex: startIndex,
        initialPosition: Duration.zero,
      );
      if (session != _playSessionId) return;

      // Never await _audioPlayer.play() in just_audio — it completes only when playback stops.
      unawaited(_audioPlayer.play());
    } catch (_) {
      if (session != _playSessionId) return;
      _isAudioLoading = false;
      _isAudioPlaying = false;
      _audioError = _settings.isArabic
          ? 'تعذّر تشغيل التلاوة — تحقق من الاتصال بالإنترنت'
          : 'Could not stream recitation — please check internet connection';
      notifyListeners();
    }
  }

  Future<void> seekNextAyah() async {
    if (_audioPlayer.hasNext) {
      await _audioPlayer.seekToNext();
    } else if (_playlistSurah != null && _playlistSurah!.number < 114) {
      final next = surahByNumber(_playlistSurah!.number + 1);
      if (next != null && next.ayahs.isNotEmpty) {
        await playAyah(next, next.ayahs.first, continuous: true);
      }
    }
  }

  Future<void> seekPreviousAyah() async {
    if (_audioPlayer.hasPrevious) {
      await _audioPlayer.seekToPrevious();
    }
  }

  Future<void> stopAudio() async {
    _playSessionId++;
    _advancingSurah = false;
    _continuousPlayback = false;
    await _audioPlayer.stop();
    _isAudioPlaying = false;
    _isAudioLoading = false;
    _playingGlobalAyah = null;
    _playingQariId = null;
    notifyListeners();
  }

  Future<void> syncDailyAyahWidget() async {
    final data = dailyAyah;
    if (data == null) return;
    await _widgetSyncService.syncDailyAyah(data, isArabic: _settings.isArabic);
  }

  @override
  void dispose() {
    _indexSub?.cancel();
    _playerSub?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }
}
