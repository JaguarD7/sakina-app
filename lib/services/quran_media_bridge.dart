import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Bridges Flutter Quran playback with native lock-screen media controls
/// (Android MediaSession & iOS MPNowPlayingInfoCenter / MPRemoteCommandCenter).
class QuranMediaBridge {
  static const MethodChannel _channel =
      MethodChannel('com.sakina.app.sakina/quran_media');

  VoidCallback? onPlayPause;
  VoidCallback? onNext;
  VoidCallback? onPrevious;
  VoidCallback? onStop;

  bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  QuranMediaBridge() {
    if (isSupported) {
      _channel.setMethodCallHandler(_handleCall);
    }
  }

  Future<dynamic> _handleCall(MethodCall call) async {
    if (call.method != 'onMediaAction') return null;
    final args = call.arguments;
    final action = args is Map ? args['action'] as String? : null;
    switch (action) {
      case 'playPause':
        onPlayPause?.call();
        break;
      case 'next':
        onNext?.call();
        break;
      case 'previous':
        onPrevious?.call();
        break;
      case 'stop':
        onStop?.call();
        break;
    }
    return null;
  }

  Future<void> updatePlayback({
    required String title,
    required String subtitle,
    required bool isPlaying,
  }) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod('updatePlayback', {
        'title': title,
        'subtitle': subtitle,
        'isPlaying': isPlaying,
      });
    } catch (_) {}
  }

  Future<void> stop() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod('stop');
    } catch (_) {}
  }
}
