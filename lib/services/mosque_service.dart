import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../data/models/mosque_models.dart';

class NativeMosqueStatus {
  final bool hasDndPermission;
  final bool hasNotificationPermission;
  final bool isIgnoringBatteryOptimizations;
  final bool isServiceRunning;
  final bool isSilencedBySakina;
  final String? activeMosqueName;
  final int ringerMode;
  final double? lastCheckAccuracy;
  final int lastCheckMs;
  final String? nearestMosqueName;
  final double? nearestDistanceMeters;

  const NativeMosqueStatus({
    this.hasDndPermission = false,
    this.hasNotificationPermission = true,
    this.isIgnoringBatteryOptimizations = true,
    this.isServiceRunning = false,
    this.isSilencedBySakina = false,
    this.activeMosqueName,
    this.ringerMode = 2,
    this.lastCheckAccuracy,
    this.lastCheckMs = 0,
    this.nearestMosqueName,
    this.nearestDistanceMeters,
  });
}

class MosqueService {
  static const MethodChannel _channel =
      MethodChannel('com.sakina.app.sakina/mosque_silent');

  static const List<String> _overpassMirrors = [
    'https://maps.mail.ru/osm/tools/overpass/api/interpreter',
    'https://overpass-api.de/api/interpreter',
    'https://overpass.kumi.systems/api/interpreter',
  ];

  bool get isAndroidSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  bool get isIosSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  bool get isSupportedPlatform => isAndroidSupported || isIosSupported;

  /// Fetches nearby mosques from BOTH commercial Esri ArcGIS POIs (HERE/TomTom)
  /// and expanded OpenStreetMap Overpass (`node`/`way`/`relation` + `building=mosque`)
  /// in parallel, then merges and deduplicates within 35m.
  Future<List<MosquePlace>> fetchNearbyMosques({
    required double latitude,
    required double longitude,
    int searchRadiusMeters = 3000,
  }) async {
    final results = await Future.wait<List<MosquePlace>>([
      _fetchFromEsri(
        latitude: latitude,
        longitude: longitude,
        searchRadiusMeters: searchRadiusMeters,
      ),
      _fetchFromOverpass(
        latitude: latitude,
        longitude: longitude,
        searchRadiusMeters: searchRadiusMeters,
      ),
    ]);

    return mergeAndDeduplicateMosques(
      results[0],
      results[1],
      latitude,
      longitude,
    );
  }

  Future<List<MosquePlace>> _fetchFromEsri({
    required double latitude,
    required double longitude,
    required int searchRadiusMeters,
  }) async {
    try {
      final uri = Uri.parse(
        'https://geocode.arcgis.com/arcgis/rest/services/World/GeocodeServer/findAddressCandidates',
      ).replace(
        queryParameters: {
          'f': 'json',
          'category': 'Mosque',
          'location': '$longitude,$latitude',
          'distance': '$searchRadiusMeters',
          'maxLocations': '50',
          'outFields': 'PlaceName,Place_addr,Type',
          'langCode': 'ar',
        },
      );
      final resp = await http
          .get(uri, headers: const {'User-Agent': 'SakinaIslamicApp/2.1'})
          .timeout(const Duration(seconds: 9));
      if (resp.statusCode != 200) return const [];
      return parseEsriResponse(
        utf8.decode(resp.bodyBytes),
        latitude,
        longitude,
        maxDistanceMeters: searchRadiusMeters + 500,
      );
    } catch (_) {
      return const [];
    }
  }

  Future<List<MosquePlace>> _fetchFromOverpass({
    required double latitude,
    required double longitude,
    required int searchRadiusMeters,
  }) async {
    final query = '[out:json][timeout:10];('
        'node["amenity"="place_of_worship"]["religion"="muslim"](around:$searchRadiusMeters,$latitude,$longitude);'
        'way["amenity"="place_of_worship"]["religion"="muslim"](around:$searchRadiusMeters,$latitude,$longitude);'
        'relation["amenity"="place_of_worship"]["religion"="muslim"](around:$searchRadiusMeters,$latitude,$longitude);'
        'node["building"="mosque"](around:$searchRadiusMeters,$latitude,$longitude);'
        'way["building"="mosque"](around:$searchRadiusMeters,$latitude,$longitude);'
        ');out center tags 120;';

    for (final mirror in _overpassMirrors) {
      try {
        final resp = await http
            .post(
              Uri.parse(mirror),
              headers: const {
                'Content-Type':
                    'application/x-www-form-urlencoded; charset=UTF-8',
                'User-Agent': 'SakinaIslamicApp/2.1',
              },
              body: {'data': query},
            )
            .timeout(const Duration(seconds: 10));
        if (resp.statusCode == 200) {
          final parsed = parseOverpassResponse(
            utf8.decode(resp.bodyBytes),
            latitude,
            longitude,
          );
          if (parsed.isNotEmpty) return parsed;
        }
      } catch (_) {
        // Try next Overpass mirror.
      }
    }
    return const [];
  }

  /// Parses Esri ArcGIS World GeocodeServer (`category=Mosque`) JSON response.
  static List<MosquePlace> parseEsriResponse(
    String body,
    double userLat,
    double userLng, {
    int maxDistanceMeters = 3500,
  }) {
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) return const [];
    final candidates = decoded['candidates'];
    if (candidates is! List) return const [];

    final places = <MosquePlace>[];
    for (var i = 0; i < candidates.length; i++) {
      final c = candidates[i];
      if (c is! Map<String, dynamic>) continue;
      final loc = c['location'];
      if (loc is! Map) continue;
      final x = loc['x'];
      final y = loc['y'];
      if (x is! num || y is! num) continue;

      final lat = y.toDouble();
      final lng = x.toDouble();
      final dist = MosqueGeofenceEvaluator.distanceMeters(
        userLat,
        userLng,
        lat,
        lng,
      );
      if (dist > maxDistanceMeters) continue;

      final attrs = c['attributes'] as Map?;
      final placeName = (attrs?['PlaceName'] as String?)?.trim() ?? '';
      final fallbackAddr = (c['address'] as String?)?.trim() ?? '';
      final name = placeName.isNotEmpty
          ? placeName
          : (fallbackAddr.isNotEmpty ? fallbackAddr : 'مسجد قريب');
      final placeAddr = (attrs?['Place_addr'] as String?)?.trim();
      final cleanId =
          'esri_${lat.toStringAsFixed(5)}_${lng.toStringAsFixed(5)}';

      places.add(
        MosquePlace(
          id: cleanId,
          nameAr: name,
          nameEn: name,
          latitude: lat,
          longitude: lng,
          isCustom: false,
          source: 'esri',
          address: (placeAddr != null && placeAddr.isNotEmpty) ? placeAddr : null,
        ),
      );
    }

    places.sort((a, b) {
      final da = MosqueGeofenceEvaluator.distanceMeters(
        userLat,
        userLng,
        a.latitude,
        a.longitude,
      );
      final db = MosqueGeofenceEvaluator.distanceMeters(
        userLat,
        userLng,
        b.latitude,
        b.longitude,
      );
      return da.compareTo(db);
    });
    return places;
  }

  /// Parses Overpass JSON (`node`, `way`, and `relation` with `center`), preferring
  /// `name:ar` over `name`, deduplicating within 25m (preferring named entries),
  /// and sorting by ascending distance from `(userLat, userLng)`.
  static List<MosquePlace> parseOverpassResponse(
    String body,
    double userLat,
    double userLng,
  ) {
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) return const [];
    final elements = decoded['elements'];
    if (elements is! List) return const [];

    final rawPlaces = <MosquePlace>[];
    for (final el in elements) {
      if (el is! Map<String, dynamic>) continue;
      final type = el['type'] as String? ?? 'node';
      final idNum = el['id'];

      double? lat;
      double? lng;
      if (el['lat'] is num && el['lon'] is num) {
        lat = (el['lat'] as num).toDouble();
        lng = (el['lon'] as num).toDouble();
      } else if (el['center'] is Map<String, dynamic>) {
        final c = el['center'] as Map<String, dynamic>;
        if (c['lat'] is num && c['lon'] is num) {
          lat = (c['lat'] as num).toDouble();
          lng = (c['lon'] as num).toDouble();
        }
      }
      if (lat == null || lng == null) continue;

      final tags = el['tags'] as Map<String, dynamic>?;
      final tagNameAr = (tags?['name:ar'] as String?)?.trim() ?? '';
      final tagName = (tags?['name'] as String?)?.trim() ?? '';
      final tagNameEn = (tags?['name:en'] as String?)?.trim() ?? '';
      final street = (tags?['addr:street'] as String?)?.trim() ?? '';
      final district = (tags?['addr:suburb'] as String?)?.trim() ?? '';
      final address = [street, district].where((s) => s.isNotEmpty).join('، ');

      final nameAr = tagNameAr.isNotEmpty
          ? tagNameAr
          : (tagName.isNotEmpty ? tagName : 'مسجد قريب');
      final nameEn = tagNameEn.isNotEmpty
          ? tagNameEn
          : (tagName.isNotEmpty
              ? tagName
              : (tagNameAr.isNotEmpty ? tagNameAr : 'Nearby Mosque'));

      rawPlaces.add(
        MosquePlace(
          id: 'osm_${type}_$idNum',
          nameAr: nameAr,
          nameEn: nameEn,
          latitude: lat,
          longitude: lng,
          isCustom: false,
          source: 'osm',
          address: address.isNotEmpty ? address : null,
        ),
      );
    }

    // Deduplicate mosques within 25 meters, keeping named entries over unnamed ones.
    final deduped = <MosquePlace>[];
    for (final candidate in rawPlaces) {
      final existingIdx = deduped.indexWhere(
        (m) =>
            MosqueGeofenceEvaluator.distanceMeters(
              m.latitude,
              m.longitude,
              candidate.latitude,
              candidate.longitude,
            ) <
            25.0,
      );
      if (existingIdx == -1) {
        deduped.add(candidate);
      } else {
        final existing = deduped[existingIdx];
        if (!existing.hasSpecificName && candidate.hasSpecificName) {
          deduped[existingIdx] = candidate;
        }
      }
    }

    deduped.sort((a, b) {
      final da = MosqueGeofenceEvaluator.distanceMeters(
        userLat,
        userLng,
        a.latitude,
        a.longitude,
      );
      final db = MosqueGeofenceEvaluator.distanceMeters(
        userLat,
        userLng,
        b.latitude,
        b.longitude,
      );
      return da.compareTo(db);
    });

    return deduped;
  }

  static bool _containsArabic(String s) =>
      RegExp(r'[\u0600-\u06FF]').hasMatch(s);

  /// Merges Esri commercial mosque POIs with OSM Overpass mosques, deduplicating
  /// within 35 meters while preferring specific Arabic names and preserving address.
  static List<MosquePlace> mergeAndDeduplicateMosques(
    List<MosquePlace> esriPlaces,
    List<MosquePlace> osmPlaces,
    double userLat,
    double userLng,
  ) {
    final merged = <MosquePlace>[...esriPlaces];
    for (final candidate in osmPlaces) {
      final existingIdx = merged.indexWhere(
        (m) =>
            MosqueGeofenceEvaluator.distanceMeters(
              m.latitude,
              m.longitude,
              candidate.latitude,
              candidate.longitude,
            ) <
            35.0,
      );
      if (existingIdx == -1) {
        merged.add(candidate);
      } else {
        final existing = merged[existingIdx];
        final preferCandidateName = (!existing.hasSpecificName &&
                candidate.hasSpecificName) ||
            (!_containsArabic(existing.nameAr) &&
                _containsArabic(candidate.nameAr) &&
                candidate.hasSpecificName);
        final betterNameAr =
            preferCandidateName ? candidate.nameAr : existing.nameAr;
        final betterNameEn = existing.nameEn.isNotEmpty &&
                !_containsArabic(existing.nameEn)
            ? existing.nameEn
            : (candidate.hasSpecificName ? candidate.nameEn : existing.nameEn);
        final mergedAddress = (existing.address?.isNotEmpty == true)
            ? existing.address
            : candidate.address;
        merged[existingIdx] = existing.copyWith(
          nameAr: betterNameAr,
          nameEn: betterNameEn,
          address: mergedAddress,
          source: existing.source == candidate.source
              ? existing.source
              : 'merged',
        );
      }
    }

    merged.sort((a, b) {
      final da = MosqueGeofenceEvaluator.distanceMeters(
        userLat,
        userLng,
        a.latitude,
        a.longitude,
      );
      final db = MosqueGeofenceEvaluator.distanceMeters(
        userLat,
        userLng,
        b.latitude,
        b.longitude,
      );
      return da.compareTo(db);
    });
    return merged;
  }

  Future<bool> openInGoogleMaps(
    double lat,
    double lng,
    String label,
  ) async {
    if (!isSupportedPlatform) return false;
    try {
      return (await _channel.invokeMethod<bool>('openExternalMap', {
            'lat': lat,
            'lng': lng,
            'label': label,
          })) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<NativeMosqueStatus> getStatus() async {
    if (!isSupportedPlatform) return const NativeMosqueStatus();
    try {
      final map = await _channel.invokeMapMethod<String, dynamic>('getStatus');
      if (map == null) return const NativeMosqueStatus();
      return NativeMosqueStatus(
        hasDndPermission: (map['hasDndPermission'] as bool?) ?? false,
        hasNotificationPermission:
            (map['hasNotificationPermission'] as bool?) ?? true,
        isIgnoringBatteryOptimizations:
            (map['isIgnoringBatteryOptimizations'] as bool?) ?? true,
        isServiceRunning: (map['isServiceRunning'] as bool?) ?? false,
        isSilencedBySakina: (map['isSilencedBySakina'] as bool?) ?? false,
        activeMosqueName: map['activeMosqueName'] as String?,
        ringerMode: (map['ringerMode'] as num?)?.toInt() ?? 2,
        lastCheckAccuracy: (map['lastCheckAccuracy'] as num?)?.toDouble(),
        lastCheckMs: (map['lastCheckMs'] as num?)?.toInt() ?? 0,
        nearestMosqueName: map['nearestMosqueName'] as String?,
        nearestDistanceMeters:
            (map['nearestDistanceMeters'] as num?)?.toDouble(),
      );
    } catch (_) {
      return const NativeMosqueStatus();
    }
  }

  Future<bool> openDndSettings() async {
    if (!isSupportedPlatform) return false;
    try {
      return (await _channel.invokeMethod<bool>('openDndSettings')) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> openNotificationSettings() async {
    if (!isSupportedPlatform) return false;
    try {
      return (await _channel.invokeMethod<bool>('openNotificationSettings')) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> requestIgnoreBatteryOptimizations() async {
    if (!isAndroidSupported) return false;
    try {
      return (await _channel
              .invokeMethod<bool>('requestIgnoreBatteryOptimizations')) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> checkNow() async {
    if (!isAndroidSupported) return false;
    try {
      return (await _channel.invokeMethod<bool>('checkNow')) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> openAppSettings() async {
    if (!isSupportedPlatform) return false;
    try {
      return (await _channel.invokeMethod<bool>('openAppSettings')) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> syncConfig({
    required bool enabled,
    required int radiusMeters,
    required MosqueSilentAction actionMode,
    required List<MosquePlace> mosques,
  }) async {
    if (!isSupportedPlatform) return false;
    try {
      final mosquesJson = jsonEncode(mosques.map((m) => m.toJson()).toList());
      return (await _channel.invokeMethod<bool>('syncConfig', {
            'enabled': enabled,
            'radiusMeters': radiusMeters,
            'actionMode': actionMode.value,
            'mosquesJson': mosquesJson,
          })) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> enterSilentNow({
    required String mosqueName,
    required MosqueSilentAction actionMode,
  }) async {
    if (!isSupportedPlatform) return false;
    try {
      return (await _channel.invokeMethod<bool>('enterSilentNow', {
            'mosqueName': mosqueName,
            'actionMode': actionMode.value,
          })) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> restoreSoundNow() async {
    if (!isSupportedPlatform) return false;
    try {
      return (await _channel.invokeMethod<bool>('restoreSoundNow')) ?? false;
    } catch (_) {
      return false;
    }
  }
}
