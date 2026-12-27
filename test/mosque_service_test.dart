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
}
