import 'dart:async';
import 'dart:js_interop';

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

@JS('SakinaCompass')
external _SakinaCompassJS? get _sakinaCompass;

extension type _SakinaCompassJS(JSObject _) implements JSObject {
  external bool needsPermission();
  external JSPromise<JSBoolean> requestPermission();
  external void start(JSFunction onReading);
  external void stop();
}

/// Web/iPhone Safari CompassBridge wrapping `window.SakinaCompass`
/// which uses iOS Safari's hardware-fused `webkitCompassHeading` (True North).
class CompassBridge {
  CompassBridge._();

  static bool get needsUserGesture =>
      _sakinaCompass?.needsPermission() ?? false;

  static Future<bool> requestPermission() async {
    final js = _sakinaCompass;
    if (js == null) return false;
    try {
      final res = await js.requestPermission().toDart;
      return res.toDart;
    } catch (_) {
      return false;
    }
  }

  static Stream<CompassReading> stream({
    required double latitude,
    required double longitude,
    double altitude = 0.0,
  }) {
    final js = _sakinaCompass;
    if (js == null) return const Stream.empty();

    late final StreamController<CompassReading> controller;
    controller = StreamController<CompassReading>.broadcast(
      onListen: () {
        js.start(
          ((JSNumber heading, JSNumber accuracy) {
            if (!controller.isClosed) {
              controller.add(
                CompassReading(
                  heading: heading.toDartDouble,
                  accuracy: accuracy.toDartInt,
                  fused: true,
                ),
              );
            }
          }).toJS,
        );
      },
      onCancel: () {
        try {
          js.stop();
        } catch (_) {}
      },
    );
    return controller.stream;
  }
}
