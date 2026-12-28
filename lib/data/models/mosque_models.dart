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

class MosqueGeoPoint {
  final double lat;
  final double lng;

  const MosqueGeoPoint({required this.lat, required this.lng});

  Map<String, dynamic> toJson() => {'lat': lat, 'lng': lng};

  factory MosqueGeoPoint.fromJson(Map<String, dynamic> json) {
    final lat = (json['lat'] ?? json['latitude'] ?? 0.0) as num;
    final lng = (json['lng'] ?? json['longitude'] ?? 0.0) as num;
    return MosqueGeoPoint(lat: lat.toDouble(), lng: lng.toDouble());
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MosqueGeoPoint && other.lat == lat && other.lng == lng);

  @override
  int get hashCode => Object.hash(lat, lng);
}

class MosquePlace {
  final String id;
  final String nameAr;
  final String nameEn;
  final double latitude;
  final double longitude;
  final bool isCustom;
  final double? customRadiusMeters;
  final List<MosqueGeoPoint> polygon;
  final String source; // 'esri', 'osm', 'merged', 'custom'
  final String? address;

  const MosquePlace({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.latitude,
    required this.longitude,
    this.isCustom = false,
    this.customRadiusMeters,
    this.polygon = const [],
    this.source = 'osm',
    this.address,
  });

  bool get hasPolygon => polygon.length >= 3;

  double effectiveRadius(int globalRadius) =>
      customRadiusMeters ?? globalRadius.toDouble();

  String displayName({required bool isArabic}) {
    if (isArabic) {
      return nameAr.trim().isNotEmpty ? nameAr.trim() : nameEn.trim();
    }
    return nameEn.trim().isNotEmpty ? nameEn.trim() : nameAr.trim();
  }

  bool get hasSpecificName {
    final ar = nameAr.trim();
    final en = nameEn.trim();
    return (ar.isNotEmpty && ar != 'مسجد قريب' && ar != 'مسجد') ||
        (en.isNotEmpty &&
            en.toLowerCase() != 'nearby mosque' &&
            en.toLowerCase() != 'mosque');
  }

  MosquePlace copyWith({
    String? id,
    String? nameAr,
    String? nameEn,
    double? latitude,
    double? longitude,
    bool? isCustom,
    double? customRadiusMeters,
    bool clearCustomRadius = false,
    List<MosqueGeoPoint>? polygon,
    String? source,
    String? address,
  }) {
    return MosquePlace(
      id: id ?? this.id,
      nameAr: nameAr ?? this.nameAr,
      nameEn: nameEn ?? this.nameEn,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isCustom: isCustom ?? this.isCustom,
      customRadiusMeters: clearCustomRadius
          ? null
          : (customRadiusMeters ?? this.customRadiusMeters),
      polygon: polygon ?? this.polygon,
      source: source ?? this.source,
      address: address ?? this.address,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nameAr': nameAr,
        'nameEn': nameEn,
        'latitude': latitude,
        'longitude': longitude,
        'isCustom': isCustom,
        if (customRadiusMeters != null) 'customRadiusMeters': customRadiusMeters,
        if (polygon.isNotEmpty)
          'polygon': polygon.map((p) => p.toJson()).toList(),
        'source': source,
        if (address != null && address!.isNotEmpty) 'address': address,
      };

  factory MosquePlace.fromJson(Map<String, dynamic> json) {
    final lat = (json['latitude'] ?? json['lat'] ?? 0.0) as num;
    final lng = (json['longitude'] ?? json['lng'] ?? 0.0) as num;
    final rawPoly = json['polygon'];
    final poly = <MosqueGeoPoint>[];
    if (rawPoly is List) {
      for (final item in rawPoly) {
        if (item is Map<String, dynamic>) {
          poly.add(MosqueGeoPoint.fromJson(item));
        } else if (item is Map) {
          poly.add(
            MosqueGeoPoint.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }
    final isCustom = (json['isCustom'] as bool?) ?? false;
    return MosquePlace(
      id: (json['id'] as String?) ?? '${lat.toDouble()}_${lng.toDouble()}',
      nameAr: (json['nameAr'] as String?) ?? 'مسجد قريب',
      nameEn: (json['nameEn'] as String?) ?? 'Nearby Mosque',
      latitude: lat.toDouble(),
      longitude: lng.toDouble(),
      isCustom: isCustom,
      customRadiusMeters: (json['customRadiusMeters'] as num?)?.toDouble(),
      polygon: poly,
      source: (json['source'] as String?) ?? (isCustom ? 'custom' : 'osm'),
      address: json['address'] as String?,
    );
  }
}

class MosqueGeofenceEvaluator {
  MosqueGeofenceEvaluator._();

  static const int defaultRadiusMeters = 45;
  static const int minRadiusMeters = 25;
  static const int maxRadiusMeters = 150;
  static const int minCustomRadiusMeters = 15;
  static const int maxCustomRadiusMeters = 200;
  static const int defaultExitHysteresisMeters = 35;
  static const double polygonEdgeBufferMeters = 8.0;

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

  /// Ray-casting point-in-polygon check for mosque corner zones.
  static bool isPointInPolygon(
    double lat,
    double lng,
    List<MosqueGeoPoint> polygon,
  ) {
    if (polygon.length < 3) return false;
    var inside = false;
    for (var i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
      final yi = polygon[i].lat;
      final xi = polygon[i].lng;
      final yj = polygon[j].lat;
      final xj = polygon[j].lng;

      final intersects = ((yi > lat) != (yj > lat)) &&
          (lng < (xj - xi) * (lat - yi) / ((yj - yi) == 0 ? 1e-12 : (yj - yi)) + xi);
      if (intersects) inside = !inside;
    }
    return inside;
  }

  /// Shortest distance in meters from `(pLat, pLng)` to segment `a -> b`
  /// using a local equirectangular tangent-plane projection (sub-cm accurate at <5km).
  static double distanceToSegmentMeters(
    double pLat,
    double pLng,
    MosqueGeoPoint a,
    MosqueGeoPoint b,
  ) {
    const r = 6371000.0;
    final cosLat = math.cos(_toRadians(pLat));
    double toX(double lng) => _toRadians(lng - pLng) * r * cosLat;
    double toY(double lat) => _toRadians(lat - pLat) * r;

    final ax = toX(a.lng);
    final ay = toY(a.lat);
    final bx = toX(b.lng);
    final by = toY(b.lat);

    final dx = bx - ax;
    final dy = by - ay;
    final lenSq = dx * dx + dy * dy;
    if (lenSq <= 1e-9) {
      return math.sqrt(ax * ax + ay * ay);
    }

    final t = ((-(ax * dx + ay * dy)) / lenSq).clamp(0.0, 1.0);
    final projX = ax + t * dx;
    final projY = ay + t * dy;
    return math.sqrt(projX * projX + projY * projY);
  }

  /// Distance in meters from user to a mosque zone:
  /// - `0.0` if inside the mosque's polygon
  /// - Minimum distance to polygon edges if polygon exists and outside
  /// - Haversine center distance otherwise
  static double distanceToMosqueMeters(
    double userLat,
    double userLng,
    MosquePlace mosque,
  ) {
    if (mosque.hasPolygon) {
      if (isPointInPolygon(userLat, userLng, mosque.polygon)) {
        return 0.0;
      }
      var minEdge = double.infinity;
      final n = mosque.polygon.length;
      for (var i = 0; i < n; i++) {
        final a = mosque.polygon[i];
        final b = mosque.polygon[(i + 1) % n];
        final d = distanceToSegmentMeters(userLat, userLng, a, b);
        if (d < minEdge) minEdge = d;
      }
      return minEdge.isFinite ? minEdge : distanceMeters(userLat, userLng, mosque.latitude, mosque.longitude);
    }
    return distanceMeters(userLat, userLng, mosque.latitude, mosque.longitude);
  }

  /// Geometric average centroid of polygon vertices.
  static MosqueGeoPoint polygonCentroid(List<MosqueGeoPoint> polygon) {
    if (polygon.isEmpty) return const MosqueGeoPoint(lat: 0, lng: 0);
    var sumLat = 0.0;
    var sumLng = 0.0;
    for (final p in polygon) {
      sumLat += p.lat;
      sumLng += p.lng;
    }
    return MosqueGeoPoint(
      lat: sumLat / polygon.length,
      lng: sumLng / polygon.length,
    );
  }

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

    final safeRadius = radiusMeters.clamp(minRadiusMeters, maxRadiusMeters);
    MosquePlace? nearest;
    double nearestDist = double.infinity;
    var anyTriggeredEntry = false;
    var anyWithinExitZone = false;

    for (final m in mosques) {
      final d = distanceToMosqueMeters(userLat, userLng, m);
      if (d < nearestDist) {
        nearestDist = d;
        nearest = m;
      }
      if (m.hasPolygon) {
        final insidePoly = isPointInPolygon(userLat, userLng, m.polygon);
        if (insidePoly || d <= polygonEdgeBufferMeters) {
          anyTriggeredEntry = true;
          anyWithinExitZone = true;
        } else if (d <= exitHysteresisMeters) {
          anyWithinExitZone = true;
        }
      } else {
        final eff = m.effectiveRadius(safeRadius);
        if (d <= eff) {
          anyTriggeredEntry = true;
          anyWithinExitZone = true;
        } else if (d <= eff + exitHysteresisMeters) {
          anyWithinExitZone = true;
        }
      }
    }

    final shouldSilence = !currentlySilenced && anyTriggeredEntry;
    final shouldRestore = currentlySilenced && !anyWithinExitZone;

    return (
      shouldSilence: shouldSilence,
      shouldRestore: shouldRestore,
      nearest: nearest,
      nearestDistance: nearestDist.isFinite ? nearestDist : null,
    );
  }
}
