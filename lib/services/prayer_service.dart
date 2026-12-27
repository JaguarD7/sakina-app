import 'dart:convert';
import 'dart:math' as math;

import 'package:adhan_dart/adhan_dart.dart';
import 'package:http/http.dart' as http;

import '../data/models/prayer_models.dart';

/// Hybrid prayer times service: instant offline astronomical calculation via
/// `adhan_dart` with background AlAdhan API refinement & caching.
class PrayerService {
  static const double _kaabaLat = 21.4225241;
  static const double _kaabaLng = 39.8261818;

  /// Calculates accurate local prayer times completely offline using `adhan_dart`.
  DayPrayerSchedule calculateOffline({
    required DateTime date,
    required double latitude,
    required double longitude,
    required CalculationMethodOption method,
  }) {
    final coords = Coordinates(latitude, longitude);
    final params = method.toAdhanParameters();

    final today = DateTime(date.year, date.month, date.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final tomorrow = today.add(const Duration(days: 1));

    final ptToday = PrayerTimes(
      date: today,
      coordinates: coords,
      calculationParameters: params,
      precision: false,
    );
    final ptYesterday = PrayerTimes(
      date: yesterday,
      coordinates: coords,
      calculationParameters: params,
      precision: false,
    );
    final ptTomorrow = PrayerTimes(
      date: tomorrow,
      coordinates: coords,
      calculationParameters: params,
      precision: false,
    );

    return DayPrayerSchedule(
      date: today,
      entries: [
        PrayerTimeEntry(name: PrayerName.fajr, time: ptToday.fajr.toLocal()),
        PrayerTimeEntry(name: PrayerName.sunrise, time: ptToday.sunrise.toLocal()),
        PrayerTimeEntry(name: PrayerName.dhuhr, time: ptToday.dhuhr.toLocal()),
        PrayerTimeEntry(name: PrayerName.asr, time: ptToday.asr.toLocal()),
        PrayerTimeEntry(name: PrayerName.maghrib, time: ptToday.maghrib.toLocal()),
        PrayerTimeEntry(name: PrayerName.isha, time: ptToday.isha.toLocal()),
      ],
      tomorrowFajr: ptTomorrow.fajr.toLocal(),
      yesterdayIsha: ptYesterday.isha.toLocal(),
      source: 'offline',
    );
  }

  /// Fetches prayer timings from AlAdhan API; returns `null` cleanly if offline or failed.
  Future<DayPrayerSchedule?> fetchAlAdhan({
    required DateTime date,
    required double latitude,
    required double longitude,
    required CalculationMethodOption method,
  }) async {
    final dd = date.day.toString().padLeft(2, '0');
    final mm = date.month.toString().padLeft(2, '0');
    final yyyy = date.year.toString();
    final url = Uri.parse(
      'https://api.aladhan.com/v1/timings/$dd-$mm-$yyyy'
      '?latitude=$latitude&longitude=$longitude&method=${method.alAdhanMethodId}',
    );

    try {
      final response = await http.get(url).timeout(const Duration(seconds: 7));
      if (response.statusCode != 200) return null;
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final timings = data['data']?['timings'] as Map<String, dynamic>?;
      if (timings == null) return null;

      DateTime parseTiming(String key) {
        final raw = (timings[key] as String).split(' ').first;
        final parts = raw.split(':');
        return DateTime(
          date.year,
          date.month,
          date.day,
          int.parse(parts[0]),
          int.parse(parts[1]),
        );
      }

      final offlineAdj = calculateOffline(
        date: date,
        latitude: latitude,
        longitude: longitude,
        method: method,
      );

      return DayPrayerSchedule(
        date: DateTime(date.year, date.month, date.day),
        entries: [
          PrayerTimeEntry(name: PrayerName.fajr, time: parseTiming('Fajr')),
          PrayerTimeEntry(name: PrayerName.sunrise, time: parseTiming('Sunrise')),
          PrayerTimeEntry(name: PrayerName.dhuhr, time: parseTiming('Dhuhr')),
          PrayerTimeEntry(name: PrayerName.asr, time: parseTiming('Asr')),
          PrayerTimeEntry(name: PrayerName.maghrib, time: parseTiming('Maghrib')),
          PrayerTimeEntry(name: PrayerName.isha, time: parseTiming('Isha')),
        ],
        tomorrowFajr: offlineAdj.tomorrowFajr,
        yesterdayIsha: offlineAdj.yesterdayIsha,
        source: 'aladhan',
      );
    } catch (_) {
      return null;
    }
  }

  /// Exact clockwise bearing from True North to the Kaaba (0–360°).
  double qiblaBearing(double latitude, double longitude) {
    final deg = Qibla.qibla(Coordinates(latitude, longitude));
    return (deg + 360.0) % 360.0;
  }

  /// Great-circle Haversine distance to the Kaaba in kilometers.
  double distanceToKaabaKm(double latitude, double longitude) {
    const earthRadiusKm = 6371.0;
    final dLat = _toRad(_kaabaLat - latitude);
    final dLon = _toRad(_kaabaLng - longitude);
    final lat1 = _toRad(latitude);
    final lat2 = _toRad(_kaabaLat);

    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1) * math.cos(lat2) * math.sin(dLon / 2) * math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  double _toRad(double deg) => deg * math.pi / 180.0;
}
