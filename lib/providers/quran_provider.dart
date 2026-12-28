import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../data/models/quran_models.dart';
import '../data/repositories/quran_repository.dart';
import '../services/quran_download_service.dart';
import '../services/quran_media_bridge.dart';
import '../services/storage_service.dart';
import '../services/widget_sync_service.dart';
import 'settings_provider.dart';

enum AudioPlaybackMode { idle, surah, singleAyah }

class QuranProvider extends ChangeNotifier {
  final QuranRepository _repository;
  final StorageService _storage;
  final WidgetSyncService _widgetSyncService;
  final SettingsProvider _settings;
  final QuranDownloadService _downloadService = QuranDownloadService();
  final QuranMediaBridge _mediaBridge = QuranMediaBridge();

  final AudioPlayer _audioPlayer = AudioPlayer();
  StreamSubscription<PlayerState>? _playerSub;
  VoidCallback? onWillPlay;

  bool _isLoading = true;
  String? _loadError;
  bool _tafsirLoaded = false;
  bool _translationLoaded = false;

  final Map<String, QuranBookmark> _bookmarks = {};
  int _lastReadSurah = 1;
  int _lastReadAyah = 1;

  AudioPlaybackMode _playbackMode = AudioPlaybackMode.idle;
  String? _playingQariId;
  String? _previewingQariId;
  int? _playingSurah;
  int? _playingAyah;
  int? _playingGlobalAyah;
  int _playSessionId = 0;
  bool _isAudioPlaying = false;
  bool _isAudioLoading = false;
  bool _autoAdvanceNextSurah = true;
  bool _advancingSurah = false;
  String? _audioError;

  // Offline Surah audio downloads for the currently selected Qari
  Set<int> _downloadedSurahs = {};
  final Map<int, double> _downloadProgress = {};
  int _downloadedBytes = 0;
  String? _downloadsQariId;

  QuranProvider({
    required this._repository,
    required this._storage,
    required this._widgetSyncService,
    required this._settings,
  }) {
    _loadBookmarksAndLastRead();
    _initAudioListeners();
    _initMediaBridge();
    unawaited(initialize());
    unawaited(refreshDownloads());
  }

  void _initMediaBridge() {
    _mediaBridge.onPlayPause = () {
      if (_playingSurah == null) return;
      final s = surahByNumber(_playingSurah!);
      if (s == null) return;
      if (_playbackMode == AudioPlaybackMode.surah) {
        unawaited(playSurah(s, autoAdvanceNextSurah: _autoAdvanceNextSurah));
      } else if (_playbackMode == AudioPlaybackMode.singleAyah &&
          _playingAyah != null) {
        final idx = _playingAyah! - 1;
        if (idx >= 0 && idx < s.ayahs.length) {
          unawaited(playSingleAyah(s, s.ayahs[idx]));
        }
      }
    };
    _mediaBridge.onNext = () => unawaited(playNextSurah());
    _mediaBridge.onPrevious = () => unawaited(playPreviousSurah());
    _mediaBridge.onStop = () => unawaited(stopAudio());
  }

  bool get isLoading => _isLoading;
  String? get loadError => _loadError;
  bool get tafsirLoaded => _tafsirLoaded;
  bool get translationLoaded => _translationLoaded;
  bool get supportsOfflineAudio => _downloadService.isSupported;
  Set<int> get downloadedSurahs => Set.unmodifiable(_downloadedSurahs);
  int get downloadedBytes => _downloadedBytes;
  List<Surah> get surahs => _repository.surahs;
  List<QuranBookmark> get bookmarks {
    final list = _bookmarks.values.toList();
    list.sort((a, b) => b.savedAt.compareTo(a.savedAt));
    return list;
  }

  bool isSurahDownloaded(int surahNumber) {
    if (_downloadsQariId != _settings.qari.id) {
      unawaited(refreshDownloads());
    }
    return _downloadedSurahs.contains(surahNumber);
  }

  double? downloadProgressFor(int surahNumber) => _downloadProgress[surahNumber];

  int get lastReadSurah => _lastReadSurah;
  int get lastReadAyah => _lastReadAyah;
  AudioPlaybackMode get playbackMode => _playbackMode;
  bool get isSurahMode => _playbackMode == AudioPlaybackMode.surah;
  bool get isSingleAyahMode => _playbackMode == AudioPlaybackMode.singleAyah;
  String? get previewingQariId => _previewingQariId;
  int? get playingSurah => _playingSurah;
  int? get playingAyah => _playingAyah;
  int? get playingGlobalAyah => _playingGlobalAyah;
  bool get isAudioPlaying => _isAudioPlaying;
  bool get isAudioLoading => _isAudioLoading;
  String? get audioError => _audioError;

  Stream<Duration> get audioPositionStream => _audioPlayer.positionStream;
  Stream<Duration?> get audioDurationStream => _audioPlayer.durationStream;

  bool isQariPreviewActive(String qariId) =>
      _previewingQariId == qariId && (_isAudioPlaying || _isAudioLoading);

  bool isQariPreviewLoading(String qariId) =>
      _previewingQariId == qariId && _isAudioLoading;

  bool isQariPreviewPlaying(String qariId) =>
      _previewingQariId == qariId && _isAudioPlaying;

  bool isSurahPlaying(int surahNumber) =>
      _playbackMode == AudioPlaybackMode.surah &&
      _playingSurah == surahNumber &&
      _previewingQariId == null &&
      _isAudioPlaying;

  bool isSingleAyahPlaying(int surahNumber, int ayahNumber) =>
      _playbackMode == AudioPlaybackMode.singleAyah &&
      _playingSurah == surahNumber &&
      _playingAyah == ayahNumber &&
      _isAudioPlaying;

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

  Future<void> refreshDownloads() async {
    final qariId = _settings.qari.id;
    _downloadsQariId = qariId;
    if (!_downloadService.isSupported) {
      _downloadedSurahs = {};
      _downloadedBytes = 0;
      notifyListeners();
      return;
    }
    _downloadedSurahs = await _downloadService.listDownloadedForQari(qariId);
    _downloadedBytes = await _downloadService.totalBytesForQari(qariId);
    notifyListeners();
  }

  Future<bool> downloadSurah(int surahNumber) async {
    if (!_downloadService.isSupported) return false;
    if (_downloadProgress.containsKey(surahNumber)) return false;
    final qari = _settings.qari;
    _downloadProgress[surahNumber] = 0.02;
    notifyListeners();

    final path = await _downloadService.downloadSurah(
      qari,
      surahNumber,
      onProgress: (p) {
        _downloadProgress[surahNumber] = p;
        notifyListeners();
      },
    );
    _downloadProgress.remove(surahNumber);
    await refreshDownloads();
    return path != null;
  }

  Future<void> deleteDownloadedSurah(int surahNumber) async {
    if (!_downloadService.isSupported) return;
    await _downloadService.deleteSurah(_settings.qari.id, surahNumber);
    await refreshDownloads();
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

  void _syncMediaNotification() {
    final pSurah = _playingSurah;
    if (pSurah == null) {
      unawaited(_mediaBridge.stop());
      return;
    }
    final s = surahByNumber(pSurah);
    if (s == null) return;
    final title = _playbackMode == AudioPlaybackMode.singleAyah &&
            _playingAyah != null
        ? '${s.cleanArabicName} • آية $_playingAyah'
        : s.cleanArabicName;
    final qari = QariVoice.byId(_playingQariId ?? _settings.qari.id);
    final subtitle = _settings.isArabic ? qari.nameAr : qari.nameEn;
    unawaited(
      _mediaBridge.updatePlayback(
        title: title,
        subtitle: subtitle,
        isPlaying: _isAudioPlaying,
      ),
    );
  }

  void _initAudioListeners() {
    _playerSub = _audioPlayer.playerStateStream.listen((state) {
      _isAudioPlaying = state.playing;
      _isAudioLoading = state.processingState == ProcessingState.loading ||
          state.processingState == ProcessingState.buffering;

      if (state.processingState == ProcessingState.completed) {
        if (_playbackMode == AudioPlaybackMode.singleAyah) {
          _resetPlaybackState();
          unawaited(_mediaBridge.stop());
          notifyListeners();
          return;
        }

        if (_playbackMode == AudioPlaybackMode.surah &&
            _autoAdvanceNextSurah &&
            !_advancingSurah &&
            _playingSurah != null &&
            _playingSurah! < 114) {
          final nextSurah = surahByNumber(_playingSurah! + 1);
          if (nextSurah != null) {
            _advancingSurah = true;
            unawaited(playSurah(nextSurah, autoAdvanceNextSurah: true));
            return;
          }
        }

        _resetPlaybackState();
        unawaited(_mediaBridge.stop());
      } else if (_playingSurah != null) {
        _syncMediaNotification();
      }
      notifyListeners();
    });
  }

  void _resetPlaybackState() {
    _advancingSurah = false;
    _playbackMode = AudioPlaybackMode.idle;
    _playingSurah = null;
    _playingAyah = null;
    _playingGlobalAyah = null;
    _playingQariId = null;
    _previewingQariId = null;
    _isAudioPlaying = false;
    _isAudioLoading = false;
  }

  /// Plays the entire [surah] from local offline storage if downloaded,
  /// otherwise streams as ONE continuous MP3 file (zero gaps between Ayahs).
  Future<void> playSurah(
    Surah surah, {
    bool autoAdvanceNextSurah = true,
  }) async {
    _audioError = null;
    final currentQari = _settings.qari;

    if (_playbackMode == AudioPlaybackMode.surah &&
        _playingSurah == surah.number &&
        _playingQariId == currentQari.id &&
        _isAudioPlaying) {
      await _audioPlayer.pause();
      _isAudioPlaying = false;
      _syncMediaNotification();
      notifyListeners();
      return;
    }

    if (_playbackMode == AudioPlaybackMode.surah &&
        _playingSurah == surah.number &&
        _playingQariId == currentQari.id &&
        !_isAudioPlaying &&
        _audioPlayer.processingState == ProcessingState.ready) {
      unawaited(_audioPlayer.play());
      _syncMediaNotification();
      notifyListeners();
      return;
    }

    final session = ++_playSessionId;
    onWillPlay?.call();
    _advancingSurah = false;
    _autoAdvanceNextSurah = autoAdvanceNextSurah;
    _playbackMode = AudioPlaybackMode.surah;
    _playingQariId = currentQari.id;
    _previewingQariId = null;
    _playingSurah = surah.number;
    _playingAyah = null;
    _playingGlobalAyah = null;
    _isAudioLoading = true;
    notifyListeners();

    try {
      await _audioPlayer.stop();
      if (session != _playSessionId) return;

      final localPath = await _downloadService.localPathFor(
        currentQari.id,
        surah.number,
      );
      if (session != _playSessionId) return;

      if (localPath != null) {
        await _audioPlayer.setFilePath(localPath);
      } else {
        await _audioPlayer.setUrl(currentQari.surahAudioUrlFor(surah.number));
      }
      if (session != _playSessionId) return;

      unawaited(_audioPlayer.play());
      _syncMediaNotification();
    } catch (_) {
      if (session != _playSessionId) return;
      _isAudioLoading = false;
      _isAudioPlaying = false;
      unawaited(_mediaBridge.stop());
      _audioError = _settings.isArabic
          ? 'تعذّر تشغيل تلاوة السورة — تحقق من الاتصال بالإنترنت'
          : 'Could not stream Surah recitation — please check internet connection';
      notifyListeners();
    }
  }

  /// Plays Surah Al-Fatihah as a non-destructive audition for [qari]
  /// WITHOUT changing `_settings.qari`.
  Future<void> toggleQariPreview(QariVoice qari) async {
    if (_previewingQariId == qari.id && (_isAudioPlaying || _isAudioLoading)) {
      await stopAudio();
      return;
    }

    _audioError = null;
    final session = ++_playSessionId;
    onWillPlay?.call();
    _advancingSurah = false;
    _autoAdvanceNextSurah = false;
    _playbackMode = AudioPlaybackMode.surah;
    _playingQariId = qari.id;
    _previewingQariId = qari.id;
    _playingSurah = 1;
    _playingAyah = null;
    _playingGlobalAyah = null;
    _isAudioLoading = true;
    notifyListeners();

    try {
      await _audioPlayer.stop();
      if (session != _playSessionId) return;

      final localPath = await _downloadService.localPathFor(qari.id, 1);
      if (session != _playSessionId) return;

      if (localPath != null) {
        await _audioPlayer.setFilePath(localPath);
      } else {
        await _audioPlayer.setUrl(qari.surahAudioUrlFor(1));
      }
      if (session != _playSessionId) return;

      unawaited(_audioPlayer.play());
      _syncMediaNotification();
    } catch (_) {
      if (session != _playSessionId) return;
      _isAudioLoading = false;
      _isAudioPlaying = false;
      _previewingQariId = null;
      _playingQariId = null;
      _playingSurah = null;
      _playbackMode = AudioPlaybackMode.idle;
      unawaited(_mediaBridge.stop());
      _audioError = _settings.isArabic
          ? 'تعذّر تشغيل معاينة القارئ — تحقق من الاتصال بالإنترنت'
          : 'Could not preview reciter — please check internet connection';
      notifyListeners();
    }
  }

  /// Plays ONLY the single specified [ayah] and stops cleanly when it ends.
  Future<void> playSingleAyah(Surah surah, Ayah ayah) async {
    _audioError = null;
    final currentQari = _settings.qari;

    if (_playbackMode == AudioPlaybackMode.singleAyah &&
        _playingSurah == surah.number &&
        _playingAyah == ayah.numberInSurah &&
        _playingQariId == currentQari.id &&
        _isAudioPlaying) {
      await _audioPlayer.pause();
      _isAudioPlaying = false;
      _syncMediaNotification();
      notifyListeners();
      return;
    }

    if (_playbackMode == AudioPlaybackMode.singleAyah &&
        _playingSurah == surah.number &&
        _playingAyah == ayah.numberInSurah &&
        _playingQariId == currentQari.id &&
        !_isAudioPlaying &&
        _audioPlayer.processingState == ProcessingState.ready) {
      unawaited(_audioPlayer.play());
      _syncMediaNotification();
      notifyListeners();
      return;
    }

    final session = ++_playSessionId;
    onWillPlay?.call();
    _advancingSurah = false;
    _autoAdvanceNextSurah = false;
    _playbackMode = AudioPlaybackMode.singleAyah;
    _playingQariId = currentQari.id;
    _previewingQariId = null;
    _playingSurah = surah.number;
    _playingAyah = ayah.numberInSurah;
    _playingGlobalAyah = ayah.globalNumber;
    _isAudioLoading = true;
    notifyListeners();

    try {
      await _audioPlayer.stop();
      if (session != _playSessionId) return;

      await _audioPlayer.setUrl(
        currentQari.audioUrlFor(
          surah.number,
          ayah.numberInSurah,
          ayah.globalNumber,
        ),
      );
      if (session != _playSessionId) return;

      unawaited(_audioPlayer.play());
      _syncMediaNotification();
    } catch (_) {
      if (session != _playSessionId) return;
      _isAudioLoading = false;
      _isAudioPlaying = false;
      unawaited(_mediaBridge.stop());
      _audioError = _settings.isArabic
          ? 'تعذّر تشغيل تلاوة الآية — تحقق من الاتصال بالإنترنت'
          : 'Could not stream Ayah recitation — please check internet connection';
      notifyListeners();
    }
  }

  Future<void> seekAudio(Duration position) => _audioPlayer.seek(position);

  Future<int?> playNextSurah() async {
    final current = _playingSurah;
    if (current == null || current >= 114) return null;
    final next = surahByNumber(current + 1);
    if (next == null) return null;
    await playSurah(next, autoAdvanceNextSurah: _autoAdvanceNextSurah);
    return next.number;
  }

  Future<int?> playPreviousSurah() async {
    final current = _playingSurah;
    if (current == null || current <= 1) return null;
    final prev = surahByNumber(current - 1);
    if (prev == null) return null;
    await playSurah(prev, autoAdvanceNextSurah: _autoAdvanceNextSurah);
    return prev.number;
  }

  /// Restarts the currently active Surah or single Ayah using the newly selected Qari.
  Future<void> restartWithCurrentQari() async {
    await refreshDownloads();
    final pSurah = _playingSurah;
    if (pSurah == null) return;
    final s = surahByNumber(pSurah);
    if (s == null) return;

    if (_playbackMode == AudioPlaybackMode.surah) {
      await playSurah(s, autoAdvanceNextSurah: _autoAdvanceNextSurah);
    } else if (_playbackMode == AudioPlaybackMode.singleAyah &&
        _playingAyah != null) {
      final idx = _playingAyah! - 1;
      if (idx >= 0 && idx < s.ayahs.length) {
        await playSingleAyah(s, s.ayahs[idx]);
      }
    }
  }

  Future<void> stopAudio() async {
    _playSessionId++;
    await _audioPlayer.stop();
    unawaited(_mediaBridge.stop());
    _resetPlaybackState();
    notifyListeners();
  }

  Future<void> syncDailyAyahWidget() async {
    final data = dailyAyah;
    if (data == null) return;
    await _widgetSyncService.syncDailyAyah(data, isArabic: _settings.isArabic);
  }

  @override
  void dispose() {
    _playerSub?.cancel();
    unawaited(_mediaBridge.stop());
    _audioPlayer.dispose();
    super.dispose();
  }
}
