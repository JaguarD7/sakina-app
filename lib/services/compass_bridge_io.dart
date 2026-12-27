import 'package:flutter/services.dart';

class CompassReading {
  final double heading;
  final int accuracy;
  final bool fused;

  const CompassReading({
    required this.heading,
    this.accuracy = 3,
    this.fused = true,
  });
}

class CompassBridge {
  CompassBridge._();

  static const EventChannel _channel =
      EventChannel('com.sakina.app.sakina/compass');

  static bool get needsUserGesture => false;

  static Future<bool> requestPermission() async => true;

  static Stream<CompassReading> stream({
    required double latitude,
    required double longitude,
  }) {
    return _channel.receiveBroadcastStream({
      'lat': latitude,
      'lng': longitude,
    }).where((e) => e is Map).map((dynamic e) {
      final m = e as Map;
      return CompassReading(
        heading: (m['heading'] as num).toDouble(),
        accuracy: (m['accuracy'] as num?)?.toInt() ?? 2,
        fused: (m['fused'] as bool?) ?? false,
      );
    });
  }
}
