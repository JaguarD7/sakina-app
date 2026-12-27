import 'dart:math' as math;

enum MosqueSilentAction {
  silent,
  vibrate;

  String get value => name;

  static MosqueSilentAction fromString(String? raw) =>
      raw == 'vibrate' ? MosqueSilentAction.vibrate : MosqueSilentAction.silent;

  String label({required bool isArabic}) {
    switch (this) {
      case MosqueSilentAction.silent:
        return isArabic ? 'صامت كامل' : 'Full Silent';
      case MosqueSilentAction.vibrate:
        return isArabic ? 'اهتزاز فقط' : 'Vibrate Only';
    }
  }

  String description({required bool isArabic}) {
    switch (this) {
      case MosqueSilentAction.silent:
        return isArabic
            ? 'كتم الرنين مع عدم الإزعاج (المنبّهات فقط)'
            : 'Silence ringer with DND (Alarms only)';
      case MosqueSilentAction.vibrate:
        return isArabic
            ? 'إبقاء الاهتزاز دون رنين عند دخول المسجد'
            : 'Keep vibrate on without ringing in mosque';
    }
  }
}

class MosquePlace {
  final String id;
  final String nameAr;
  final String nameEn;
  final double latitude;
  final double longitude;
  final bool isCustom;

  const MosquePlace({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.latitude,
    required this.longitude,
    this.isCustom = false,
  });

  String displayName({required bool isArabic}) {
    if (isArabic) {
      return nameAr.trim().isNotEmpty ? nameAr.trim() : nameEn.trim();
    }
    return nameEn.trim().isNotEmpty ? nameEn.trim() : nameAr.trim();
  }

  bool get hasSpecificName {
    final ar = nameAr.trim();
    final en = nameEn.trim();
    return (ar.isNotEmpty && ar != 'مسجد قريب') ||
        (en.isNotEmpty && en.toLowerCase() != 'nearby mosque');
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nameAr': nameAr,
        'nameEn': nameEn,
        'latitude': latitude,
        'longitude': longitude,
        'isCustom': isCustom,
      };

  factory MosquePlace.fromJson(Map<String, dynamic> json) {
    final lat = (json['latitude'] ?? json['lat'] ?? 0.0) as num;
    final lng = (json['longitude'] ?? json['lng'] ?? 0.0) as num;
    return MosquePlace(
      id: (json['id'] as String?) ?? '${lat.toDouble()}_${lng.toDouble()}',
      nameAr: (json['nameAr'] as String?) ?? 'مسجد قريب',
      nameEn: (json['nameEn'] as String?) ?? 'Nearby Mosque',
      latitude: lat.toDouble(),
      longitude: lng.toDouble(),
      isCustom: (json['isCustom'] as bool?) ?? false,
    );
  }
}

class MosqueGeofenceEvaluator {
  MosqueGeofenceEvaluator._();

  static const int defaultRadiusMeters = 45;
  static const int minRadiusMeters = 25;
  static const int maxRadiusMeters = 150;
  static const int defaultExitHysteresisMeters = 35;

  static double distanceMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const r = 6371000.0;
    final dLat = _toRadians(lat2 - lat1);
    final dLng = _toRadians(lng2 - lng1);
    final a = math.pow(math.sin(dLat / 2.0), 2) +
        math.cos(_toRadians(lat1)) *
            math.cos(_toRadians(lat2)) *
            math.pow(math.sin(dLng / 2.0), 2);
    final c = 2.0 * math.asin(math.sqrt(a.clamp(0.0, 1.0)));
    return r * c;
  }

  static double _toRadians(double deg) => deg * (math.pi / 180.0);

  static ({
    bool shouldSilence,
    bool shouldRestore,
    MosquePlace? nearest,
    double? nearestDistance,
  }) evaluate({
    required double userLat,
    required double userLng,
    required List<MosquePlace> mosques,
    required int radiusMeters,
    required bool currentlySilenced,
    int exitHysteresisMeters = defaultExitHysteresisMeters,
  }) {
    if (mosques.isEmpty) {
      return (
        shouldSilence: false,
        shouldRestore: false,
        nearest: null,
        nearestDistance: null,
      );
    }

    MosquePlace? nearest;
    double nearestDist = double.infinity;

    for (final m in mosques) {
      final d = distanceMeters(userLat, userLng, m.latitude, m.longitude);
      if (d < nearestDist) {
        nearestDist = d;
        nearest = m;
      }
    }

    final safeRadius = radiusMeters.clamp(minRadiusMeters, maxRadiusMeters);
    final shouldSilence = !currentlySilenced && nearestDist <= safeRadius;
    final shouldRestore =
        currentlySilenced && nearestDist > (safeRadius + exitHysteresisMeters);

    return (
      shouldSilence: shouldSilence,
      shouldRestore: shouldRestore,
      nearest: nearest,
      nearestDistance: nearestDist.isFinite ? nearestDist : null,
    );
  }
}
