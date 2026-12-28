import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/models/mosque_models.dart';
import 'package:sakina/services/mosque_service.dart';

void main() {
  group('MosqueService.parseOverpassResponse', () {
    test('parses node and way center, prefers name:ar, dedupes within 25m, and sorts by distance', () {
      const userLat = 24.7136;
      const userLng = 46.6753;

      final payload = jsonEncode({
        'elements': [
          // Farther mosque (way with center)
          {
            'type': 'way',
            'id': 200,
            'center': {'lat': 24.7186, 'lon': 46.6753},
            'tags': {
              'name': 'Al Rajhi Mosque',
              'name:ar': 'جامع الراجحي',
            },
          },
          // Unnamed node within 25m of the closer mosque below -> should be deduped in favor of named
          {
            'type': 'node',
            'id': 101,
            'lat': 24.7140,
            'lon': 46.6753,
            'tags': {'amenity': 'place_of_worship'},
          },
          // Named node ~5m away from node 101
          {
            'type': 'node',
            'id': 102,
            'lat': 24.71404,
            'lon': 46.67531,
            'tags': {
              'name': 'Al Olaya Mosque',
              'name:ar': 'مسجد العليا',
              'name:en': 'Al Olaya Mosque',
            },
          },
          // Mosque with only generic name tag
          {
            'type': 'node',
            'id': 103,
            'lat': 24.7155,
            'lon': 46.6753,
            'tags': {'name': 'Masjid Al Noor'},
          },
        ],
      });

      final results = MosqueService.parseOverpassResponse(
        payload,
        userLat,
        userLng,
      );

      expect(results.length, 3);
      // Sorted ascending by distance: العليا (~49m), Al Noor (~211m), الراجحي (~556m)
      expect(results[0].nameAr, 'مسجد العليا');
      expect(results[0].nameEn, 'Al Olaya Mosque');
      expect(results[0].id, 'osm_node_102');

      expect(results[1].nameAr, 'Masjid Al Noor');
      expect(results[1].id, 'osm_node_103');

      expect(results[2].nameAr, 'جامع الراجحي');
      expect(results[2].nameEn, 'Al Rajhi Mosque');
      expect(results[2].id, 'osm_way_200');
    });
  });

  group('MosqueGeofenceEvaluator.evaluate', () {
    const mosque = MosquePlace(
      id: 'm1',
      nameAr: 'جامع الملك فهد',
      nameEn: 'King Fahd Mosque',
      latitude: 24.7136,
      longitude: 46.6753,
    );

    // 1 degree latitude ~= 111,320 meters
    double latOffsetMeters(double meters) => 24.7136 + (meters / 111320.0);

    test('triggers silence inside 45m radius', () {
      final res = MosqueGeofenceEvaluator.evaluate(
        userLat: latOffsetMeters(30),
        userLng: 46.6753,
        mosques: const [mosque],
        radiusMeters: 45,
        currentlySilenced: false,
      );
      expect(res.shouldSilence, isTrue);
      expect(res.shouldRestore, isFalse);
      expect(res.nearest?.id, 'm1');
    });

    test('does not silence outside 45m radius', () {
      final res = MosqueGeofenceEvaluator.evaluate(
        userLat: latOffsetMeters(60),
        userLng: 46.6753,
        mosques: const [mosque],
        radiusMeters: 45,
        currentlySilenced: false,
      );
      expect(res.shouldSilence, isFalse);
      expect(res.shouldRestore, isFalse);
    });

    test('stays silent at 60m due to 35m exit hysteresis (45 + 35 = 80m)', () {
      final res = MosqueGeofenceEvaluator.evaluate(
        userLat: latOffsetMeters(60),
        userLng: 46.6753,
        mosques: const [mosque],
        radiusMeters: 45,
        currentlySilenced: true,
      );
      expect(res.shouldSilence, isFalse);
      expect(res.shouldRestore, isFalse);
    });

    test('restores sound beyond 80m (radius + hysteresis)', () {
      final res = MosqueGeofenceEvaluator.evaluate(
        userLat: latOffsetMeters(90),
        userLng: 46.6753,
        mosques: const [mosque],
        radiusMeters: 45,
        currentlySilenced: true,
      );
      expect(res.shouldSilence, isFalse);
      expect(res.shouldRestore, isTrue);
    });
  });

  group('Esri ArcGIS parsing & Esri+OSM merge', () {
    test('parseEsriResponse extracts PlaceName, address, filters range, and sorts', () {
      const userLat = 24.7136;
      const userLng = 46.6753;

      final body = jsonEncode({
        'candidates': [
          {
            'address': 'مسجد بعيد',
            'location': {'x': 46.6753, 'y': 24.8000}, // > 9km away -> filtered
            'attributes': {
              'PlaceName': 'مسجد خارج النطاق',
              'Place_addr': 'الرياض',
            },
          },
          {
            'address': 'مسجد العليا مول',
            'location': {'x': 46.673068, 'y': 24.714136},
            'attributes': {
              'PlaceName': 'مسجد العليا مول',
              'Place_addr': 'الرياض, 12215',
            },
          },
          {
            'address': 'مسجد عبدالله بن مسعود',
            'location': {'x': 46.676951, 'y': 24.714822},
            'attributes': {
              'PlaceName': 'مسجد عبدالله بن مسعود رضي الله عنه',
              'Place_addr': 'شارع عامر بن يزيد, الرياض',
            },
          },
        ],
      });

      final parsed = MosqueService.parseEsriResponse(
        body,
        userLat,
        userLng,
        maxDistanceMeters: 3500,
      );
      expect(parsed.length, 2);
      expect(parsed[0].nameAr, 'مسجد عبدالله بن مسعود رضي الله عنه');
      expect(parsed[0].source, 'esri');
      expect(parsed[0].address, 'شارع عامر بن يزيد, الرياض');
      expect(parsed[1].nameAr, 'مسجد العليا مول');
    });

    test('mergeAndDeduplicateMosques merges overlapping Esri & OSM entries within 35m', () {
      const userLat = 24.7136;
      const userLng = 46.6753;

      const esri = [
        MosquePlace(
          id: 'esri_1',
          nameAr: 'مسجد العليا',
          nameEn: 'مسجد العليا',
          latitude: 24.7140,
          longitude: 46.6753,
          source: 'esri',
          address: 'طريق العليا، الرياض',
        ),
      ];
      const osm = [
        MosquePlace(
          id: 'osm_1',
          nameAr: 'مسجد العليا الكبير',
          nameEn: 'Al Olaya Mosque',
          latitude: 24.7141, // ~11m away -> merged
          longitude: 46.67535,
          source: 'osm',
        ),
        MosquePlace(
          id: 'osm_2',
          nameAr: 'جامع النور',
          nameEn: 'Al Noor Mosque',
          latitude: 24.7170, // ~380m away -> kept
          longitude: 46.6753,
          source: 'osm',
        ),
      ];

      final merged = MosqueService.mergeAndDeduplicateMosques(
        esri,
        osm,
        userLat,
        userLng,
      );
      expect(merged.length, 2);
      expect(merged[0].source, 'merged');
      expect(merged[0].address, 'طريق العليا، الرياض');
      expect(merged[0].nameEn, 'Al Olaya Mosque');
      expect(merged[1].nameAr, 'جامع النور');
      expect(merged[1].source, 'osm');
    });
  });

  group('Polygon & custom-radius geofencing', () {
    // ~40m x 40m square centered around (24.7136, 46.6753)
    const dLat = 0.00018; // ~20m
    const dLng = 0.00020; // ~20m
    const polyMosque = MosquePlace(
      id: 'poly_1',
      nameAr: 'جامع المضلّع',
      nameEn: 'Polygon Mosque',
      latitude: 24.7136,
      longitude: 46.6753,
      isCustom: true,
      source: 'custom',
      polygon: [
        MosqueGeoPoint(lat: 24.7136 - dLat, lng: 46.6753 - dLng),
        MosqueGeoPoint(lat: 24.7136 - dLat, lng: 46.6753 + dLng),
        MosqueGeoPoint(lat: 24.7136 + dLat, lng: 46.6753 + dLng),
        MosqueGeoPoint(lat: 24.7136 + dLat, lng: 46.6753 - dLng),
      ],
    );

    test('triggers inside polygon and computes centroid accurately', () {
      final c = MosqueGeofenceEvaluator.polygonCentroid(polyMosque.polygon);
      expect(c.lat, closeTo(24.7136, 0.00001));
      expect(c.lng, closeTo(46.6753, 0.00001));

      expect(
        MosqueGeofenceEvaluator.distanceToMosqueMeters(
          24.7136,
          46.6753,
          polyMosque,
        ),
        0.0,
      );

      final res = MosqueGeofenceEvaluator.evaluate(
        userLat: 24.7136,
        userLng: 46.6753,
        mosques: const [polyMosque],
        radiusMeters: 45,
        currentlySilenced: false,
      );
      expect(res.shouldSilence, isTrue);
      expect(res.shouldRestore, isFalse);
    });

    test('triggers within 8m edge buffer outside polygon', () {
      // Top edge is 24.7136 + 0.00018. Add ~5m (0.000045°).
      final res = MosqueGeofenceEvaluator.evaluate(
        userLat: 24.7136 + dLat + 0.000045,
        userLng: 46.6753,
        mosques: const [polyMosque],
        radiusMeters: 45,
        currentlySilenced: false,
      );
      expect(res.shouldSilence, isTrue);
    });

    test('respects exit hysteresis beyond polygon edge', () {
      // ~20m beyond edge -> stay silent while silenced
      final hold = MosqueGeofenceEvaluator.evaluate(
        userLat: 24.7136 + dLat + 0.00018,
        userLng: 46.6753,
        mosques: const [polyMosque],
        radiusMeters: 45,
        currentlySilenced: true,
      );
      expect(hold.shouldRestore, isFalse);

      // ~50m beyond edge -> restore sound (> 35m hysteresis)
      final exit = MosqueGeofenceEvaluator.evaluate(
        userLat: 24.7136 + dLat + 0.00045,
        userLng: 46.6753,
        mosques: const [polyMosque],
        radiusMeters: 45,
        currentlySilenced: true,
      );
      expect(exit.shouldRestore, isTrue);
    });

    test('uses per-mosque customRadiusMeters over global radius', () {
      const smallMosque = MosquePlace(
        id: 'c_small',
        nameAr: 'مسجد صغير',
        nameEn: 'Small Mosque',
        latitude: 24.7136,
        longitude: 46.6753,
        isCustom: true,
        customRadiusMeters: 20.0,
        source: 'custom',
      );

      // 30m away -> outside custom 20m even though global is 45m
      final res = MosqueGeofenceEvaluator.evaluate(
        userLat: 24.7136 + (30.0 / 111320.0),
        userLng: 46.6753,
        mosques: const [smallMosque],
        radiusMeters: 45,
        currentlySilenced: false,
      );
      expect(res.shouldSilence, isFalse);
    });
  });
}
