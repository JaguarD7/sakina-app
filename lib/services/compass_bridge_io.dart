import 'package:flutter/services.dart';

class CompassReading {
  final double heading;
  final int accuracy;
  final bool fused;
  final double declinationDeg;
  final double fieldStrengthUt;
  final double tiltDeg;

  const CompassReading({
    required this.heading,
    this.accuracy = 3,
    this.fused = true,
    this.declinationDeg = 0.0,
    this.fieldStrengthUt = 45.0,
    this.tiltDeg = 0.0,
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
    double altitude = 0.0,
  }) {
    return _channel.receiveBroadcastStream({
      'lat': latitude,
      'lng': longitude,
      'alt': altitude,
    }).where((e) => e is Map).map((dynamic e) {
      final m = e as Map;
      return CompassReading(
        heading: (m['heading'] as num).toDouble(),
        accuracy: (m['accuracy'] as num?)?.toInt() ?? 2,
        fused: (m['fused'] as bool?) ?? false,
        declinationDeg: (m['declination'] as num?)?.toDouble() ?? 0.0,
        fieldStrengthUt: (m['fieldStrengthUt'] as num?)?.toDouble() ?? 45.0,
        tiltDeg: (m['tiltDeg'] as num?)?.toDouble() ?? 0.0,
      );
    });
  }
}
