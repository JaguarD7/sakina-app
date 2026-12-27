import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../data/models/mosque_models.dart';

class NativeMosqueStatus {
  final bool hasDndPermission;
  final bool isServiceRunning;
  final bool isSilencedBySakina;
  final String? activeMosqueName;
  final int ringerMode;

  const NativeMosqueStatus({
    this.hasDndPermission = false,
    this.isServiceRunning = false,
    this.isSilencedBySakina = false,
    this.activeMosqueName,
    this.ringerMode = 2,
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

  Future<List<MosquePlace>> fetchNearbyMosques({
    required double latitude,
    required double longitude,
    int searchRadiusMeters = 2000,
  }) async {
    final query =
        '[out:json][timeout:10];('
        'node["amenity"="place_of_worship"]["religion"="muslim"](around:$searchRadiusMeters,$latitude,$longitude);'
        'way["amenity"="place_of_worship"]["religion"="muslim"](around:$searchRadiusMeters,$latitude,$longitude);'
        ');out center tags 40;';

    for (final mirror in _overpassMirrors) {
      try {
        final resp = await http
            .post(
              Uri.parse(mirror),
              headers: const {
                'Content-Type':
                    'application/x-www-form-urlencoded; charset=UTF-8',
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

  /// Parses Overpass JSON (`node` and `way` with `center`), preferring `name:ar`
  /// over `name`, deduplicating within 25m (preferring named entries), and sorting
  /// by ascending distance from `(userLat, userLng)`.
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

  Future<NativeMosqueStatus> getStatus() async {
    if (!isAndroidSupported) return const NativeMosqueStatus();
    try {
      final map = await _channel.invokeMapMethod<String, dynamic>('getStatus');
      if (map == null) return const NativeMosqueStatus();
      return NativeMosqueStatus(
        hasDndPermission: (map['hasDndPermission'] as bool?) ?? false,
        isServiceRunning: (map['isServiceRunning'] as bool?) ?? false,
        isSilencedBySakina: (map['isSilencedBySakina'] as bool?) ?? false,
        activeMosqueName: map['activeMosqueName'] as String?,
        ringerMode: (map['ringerMode'] as num?)?.toInt() ?? 2,
      );
    } catch (_) {
      return const NativeMosqueStatus();
    }
  }

  Future<bool> openDndSettings() async {
    if (!isAndroidSupported) return false;
    try {
      return (await _channel.invokeMethod<bool>('openDndSettings')) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> openAppSettings() async {
    if (!isAndroidSupported) return false;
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
    if (!isAndroidSupported) return false;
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
    if (!isAndroidSupported) return false;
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
    if (!isAndroidSupported) return false;
    try {
      return (await _channel.invokeMethod<bool>('restoreSoundNow')) ?? false;
    } catch (_) {
      return false;
    }
  }
}
