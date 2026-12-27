import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../data/models/prayer_models.dart';

/// Dedicated audio player for full-length Muezzin Adhan previews and automatic
/// live in-app Adhan playback when a prayer time arrives.
class AdhanAudioProvider extends ChangeNotifier {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<PlayerState>? _sub;
  VoidCallback? onWillPlay;

  MuezzinVoice? _playingMuezzin;
  PrayerName? _activePrayer;
  bool _isPlaying = false;
  bool _isLoading = false;
  bool _isLiveAdhan = false;
  String? _error;
  int _sessionId = 0;

  AdhanAudioProvider({this.onWillPlay}) {
    _sub = _player.playerStateStream.listen((state) {
      _isPlaying = state.playing;
      _isLoading = state.processingState == ProcessingState.loading ||
          state.processingState == ProcessingState.buffering;

      if (state.processingState == ProcessingState.completed) {
        _resetState();
      }
      notifyListeners();
    });
  }

  MuezzinVoice? get playingMuezzin => _playingMuezzin;
  PrayerName? get activePrayer => _activePrayer;
  bool get isPlaying => _isPlaying;
  bool get isLoading => _isLoading;
  bool get isLiveAdhan => _isLiveAdhan;
  bool get isActive => _playingMuezzin != null && (_isPlaying || _isLoading);
  String? get error => _error;

  bool isMuezzinActive(String muezzinId) =>
      _playingMuezzin?.id == muezzinId && (_isPlaying || _isLoading);

  bool isMuezzinPlaying(String muezzinId) =>
      _playingMuezzin?.id == muezzinId && _isPlaying;

  void _resetState() {
    _playingMuezzin = null;
    _activePrayer = null;
    _isPlaying = false;
    _isLoading = false;
    _isLiveAdhan = false;
  }

  /// Toggles full-length Adhan preview for [muezzin] (falls back to bundled
  /// Android raw resource if offline).
  Future<void> togglePreview(MuezzinVoice muezzin) async {
    if (_playingMuezzin?.id == muezzin.id && (_isPlaying || _isLoading)) {
      await stop();
      return;
    }
    await _startPlayback(
      muezzin: muezzin,
      prayer: null,
      liveAdhan: false,
    );
  }

  /// Plays full-length Adhan automatically when [prayer] arrives in foreground.
  Future<void> playLiveAdhan({
    required MuezzinVoice muezzin,
    required PrayerName prayer,
  }) async {
    await _startPlayback(
      muezzin: muezzin,
      prayer: prayer,
      liveAdhan: true,
    );
  }

  Future<void> _startPlayback({
    required MuezzinVoice muezzin,
    required PrayerName? prayer,
    required bool liveAdhan,
  }) async {
    onWillPlay?.call();
    final session = ++_sessionId;
    _error = null;
    _playingMuezzin = muezzin;
    _activePrayer = prayer;
    _isLiveAdhan = liveAdhan;
    _isLoading = true;
    notifyListeners();

    try {
      await _player.stop();
      if (session != _sessionId) return;

      try {
        await _player
            .setUrl(muezzin.audioUrl)
            .timeout(const Duration(seconds: 4));
      } catch (_) {
        // Offline fallback on Android using the bundled raw Adhan recording.
        if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
          await _player.setAudioSource(
            AudioSource.uri(
              Uri.parse(
                'android.resource://com.sakina.app.sakina/raw/${muezzin.androidRawResource}',
              ),
            ),
          );
        } else {
          rethrow;
        }
      }

      if (session != _sessionId) return;
      // Never await _player.play() in just_audio — it completes only when playback stops.
      unawaited(_player.play());
    } catch (_) {
      if (session != _sessionId) return;
      _resetState();
      _error = 'تعذّر تشغيل صوت الأذان — تحقق من الاتصال بالإنترنت';
      notifyListeners();
    }
  }

  Future<void> stop() async {
    _sessionId++;
    _error = null;
    try {
      await _player.stop();
    } catch (_) {}
    _resetState();
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _player.dispose();
    super.dispose();
  }
}
