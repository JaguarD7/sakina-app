import 'dart:convert';
import 'dart:math' as math;

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../data/models/prayer_models.dart';
import 'hijri_service.dart';

/// Official-first prayer times service:
/// 1. For `umm_al_qura`, fetches a 7-day rolling schedule directly from Saudi Arabia's
///    official Umm Al-Qura Calendar API (`ummulqura.org.sa` / KACST `umqserv.kacst.gov.sa`).
/// 2. Falls back to AlAdhan API (and uses AlAdhan directly for non-Umm Al-Qura methods).
/// 3. Provides instant offline astronomical calculation via `adhan_dart` (with UTC date
///    normalization and the official Ramadan 120-minute Isha interval).
class PrayerService {
  static const double _kaabaLat = 21.422487;
  static const double _kaabaLng = 39.826206;

  static const String _ummAlQuraNativeBase =
      'https://umqserv.kacst.gov.sa/api/v1/Prayer/GetPrayerByDuration';
  static const String _ummAlQuraWebBase =
      'https://sakina-islamic-app-h-779a.vercel.app/api/ummulqura/v1/Prayer/GetPrayerByDuration';

  /// Calculates accurate local prayer times completely offline using `adhan_dart`.
  DayPrayerSchedule calculateOffline({
    required DateTime date,
    required double latitude,
    required double longitude,
    required CalculationMethodOption method,
  }) {
    final coords = Coordinates(latitude, longitude);
    final today = DateTime(date.year, date.month, date.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final tomorrow = today.add(const Duration(days: 1));

    CalculationParameters paramsFor(DateTime d) {
      final p = method.toAdhanParameters();
      if (method.id == 'umm_al_qura' &&
          HijriService.getHijriDate(d).hMonth == 9) {
        p.ishaInterval = 120;
      }
      return p;
    }

    final ptToday = PrayerTimes(
      date: DateTime.utc(today.year, today.month, today.day),
      coordinates: coords,
      calculationParameters: paramsFor(today),
      precision: false,
    );
    final ptYesterday = PrayerTimes(
      date: DateTime.utc(yesterday.year, yesterday.month, yesterday.day),
      coordinates: coords,
      calculationParameters: paramsFor(yesterday),
      precision: false,
    );
    final ptTomorrow = PrayerTimes(
      date: DateTime.utc(tomorrow.year, tomorrow.month, tomorrow.day),
      coordinates: coords,
      calculationParameters: paramsFor(tomorrow),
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

  /// Parses an array returned by KACST `GetPrayerByDuration` into daily schedules.
  static List<DayPrayerSchedule> parseUmmAlQuraDurationList(
    List<dynamic> rawList, {
    required DayPrayerSchedule Function(DateTime date) offlineFallbackFor,
  }) {
    final parsed = <({DateTime date, Map<String, dynamic> times})>[];
    for (final item in rawList) {
      if (item is! Map) continue;
      final dateStr = item['date']?.toString();
      final times = item['prayerTimes'];
      if (dateStr == null || times is! Map<String, dynamic>) continue;
      final dt = DateTime.tryParse(dateStr);
      if (dt == null) continue;
      parsed.add((
        date: DateTime(dt.year, dt.month, dt.day),
        times: times,
      ));
    }

    if (parsed.isEmpty) return const [];

    DateTime parseHm(DateTime day, String raw) {
      final cleaned = raw.trim().split(' ').first;
      final parts = cleaned.split(':');
      return DateTime(
        day.year,
        day.month,
        day.day,
        int.parse(parts[0]),
        int.parse(parts[1]),
      );
    }

    final schedules = <DayPrayerSchedule>[];
    for (var i = 0; i < parsed.length; i++) {
      final cur = parsed[i];
      final d = cur.date;
      final t = cur.times;

      final fajr = t['fajr']?.toString();
      final sunrise = t['sunrise']?.toString();
      final dhuhr = t['dhuhr']?.toString();
      final asr = t['asr']?.toString();
      final maghrib = t['maghrib']?.toString();
      final isha = t['isha']?.toString();
      if ([fajr, sunrise, dhuhr, asr, maghrib, isha].any((v) => v == null)) {
        continue;
      }

      DateTime? yesterdayIsha;
      if (i > 0) {
        final prevIsha = parsed[i - 1].times['isha']?.toString();
        if (prevIsha != null) {
          yesterdayIsha = parseHm(parsed[i - 1].date, prevIsha);
        }
      }

      DateTime? tomorrowFajr;
      if (i + 1 < parsed.length) {
        final nextFajr = parsed[i + 1].times['fajr']?.toString();
        if (nextFajr != null) {
          tomorrowFajr = parseHm(parsed[i + 1].date, nextFajr);
        }
      }

      final fallback = (yesterdayIsha == null || tomorrowFajr == null)
          ? offlineFallbackFor(d)
          : null;

      schedules.add(
        DayPrayerSchedule(
          date: d,
          entries: [
            PrayerTimeEntry(name: PrayerName.fajr, time: parseHm(d, fajr!)),
            PrayerTimeEntry(
              name: PrayerName.sunrise,
              time: parseHm(d, sunrise!),
            ),
            PrayerTimeEntry(name: PrayerName.dhuhr, time: parseHm(d, dhuhr!)),
            PrayerTimeEntry(name: PrayerName.asr, time: parseHm(d, asr!)),
            PrayerTimeEntry(
              name: PrayerName.maghrib,
              time: parseHm(d, maghrib!),
            ),
            PrayerTimeEntry(name: PrayerName.isha, time: parseHm(d, isha!)),
          ],
          tomorrowFajr: tomorrowFajr ?? fallback!.tomorrowFajr,
          yesterdayIsha: yesterdayIsha ?? fallback!.yesterdayIsha,
          source: 'ummulqura',
        ),
      );
    }

    return schedules;
  }

  /// Fetches a 7-day rolling schedule (yesterday + today + next 5 days) directly
  /// from the official Saudi Umm Al-Qura Calendar API (`ummulqura.org.sa`).
  Future<List<DayPrayerSchedule>> fetchUmmAlQuraOfficial({
    required DateTime date,
    required double latitude,
    required double longitude,
  }) async {
    final start = DateTime(date.year, date.month, date.day)
        .subtract(const Duration(days: 1));
    final offsetMinutes = date.timeZoneOffset.inMinutes;
    final zoneStr = offsetMinutes % 60 == 0
        ? '${offsetMinutes ~/ 60}'
        : (offsetMinutes / 60.0).toStringAsFixed(2);

    final base = kIsWeb ? _ummAlQuraWebBase : _ummAlQuraNativeBase;
    final url = Uri.parse(base).replace(
      queryParameters: {
        'yg': start.year.toString(),
        'mg': start.month.toString().padLeft(2, '0'),
        'dg': start.day.toString().padLeft(2, '0'),
        'duration': '7',
        'lat': latitude.toStringAsFixed(4),
        'lon': longitude.toStringAsFixed(4),
        'zone': zoneStr,
        'lang': 'ar',
        'format': '24',
      },
    );

    try {
      final response = await http.get(url).timeout(const Duration(seconds: 9));
      if (response.statusCode != 200) return const [];
      dynamic decoded = jsonDecode(utf8.decode(response.bodyBytes));
      while (decoded is String) {
        decoded = jsonDecode(decoded);
      }
      if (decoded is! List) return const [];

      final method = CalculationMethodOption.byId('umm_al_qura');
      return parseUmmAlQuraDurationList(
        decoded,
        offlineFallbackFor: (d) => calculateOffline(
          date: d,
          latitude: latitude,
          longitude: longitude,
          method: method,
        ),
      );
    } catch (_) {
      return const [];
    }
  }

  /// Fetches the most authoritative online schedule(s) for [method]:
  /// Official Umm Al-Qura KACST API first when `method.id == 'umm_al_qura'`,
  /// falling back gracefully to AlAdhan API.
  Future<List<DayPrayerSchedule>> fetchOnlineSchedules({
    required DateTime date,
    required double latitude,
    required double longitude,
    required CalculationMethodOption method,
  }) async {
    if (method.id == 'umm_al_qura') {
      final official = await fetchUmmAlQuraOfficial(
        date: date,
        latitude: latitude,
        longitude: longitude,
      );
      if (official.isNotEmpty) return official;
    }

    final single = await fetchAlAdhan(
      date: date,
      latitude: latitude,
      longitude: longitude,
      method: method,
    );
    return single != null ? [single] : const [];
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

  /// Computes exact ellipsoidal WGS-84 forward azimuth (deg) and distance (km)
  /// to the verified center of the Holy Kaaba using Vincenty's inverse formula,
  /// with spherical great-circle fallback if nearly antipodal.
  ({double bearingDeg, double distanceKm}) _vincentyToKaaba(
    double latitude,
    double longitude,
  ) {
    const a = 6378137.0; // WGS-84 semi-major axis (m)
    const f = 1.0 / 298.257223563; // WGS-84 flattening
    const b = (1.0 - f) * a; // semi-minor axis (m)

    final phi1 = _toRad(latitude);
    final phi2 = _toRad(_kaabaLat);
    final l = _toRad(_kaabaLng - longitude);

    final u1 = math.atan((1.0 - f) * math.tan(phi1));
    final u2 = math.atan((1.0 - f) * math.tan(phi2));
    final sinU1 = math.sin(u1);
    final cosU1 = math.cos(u1);
    final sinU2 = math.sin(u2);
    final cosU2 = math.cos(u2);

    var lambda = l;
    double sinSigma = 0;
    double cosSigma = 0;
    double sigma = 0;
    double sinAlpha = 0;
    double cosSqAlpha = 0;
    double cos2SigmaM = 0;
    double sinLambda = 0;
    double cosLambda = 0;
    var converged = false;

    for (var i = 0; i < 100; i++) {
      sinLambda = math.sin(lambda);
      cosLambda = math.cos(lambda);
      final t1 = cosU2 * sinLambda;
      final t2 = cosU1 * sinU2 - sinU1 * cosU2 * cosLambda;
      sinSigma = math.sqrt(t1 * t1 + t2 * t2);
      if (sinSigma == 0.0) {
        return (bearingDeg: 0.0, distanceKm: 0.0);
      }
      cosSigma = sinU1 * sinU2 + cosU1 * cosU2 * cosLambda;
      sigma = math.atan2(sinSigma, cosSigma);
      sinAlpha = (cosU1 * cosU2 * sinLambda) / sinSigma;
      cosSqAlpha = 1.0 - sinAlpha * sinAlpha;
      cos2SigmaM = cosSqAlpha == 0.0
          ? 0.0
          : cosSigma - (2.0 * sinU1 * sinU2) / cosSqAlpha;
      final c = (f / 16.0) * cosSqAlpha * (4.0 + f * (4.0 - 3.0 * cosSqAlpha));
      final lambdaPrev = lambda;
      lambda = l +
          (1.0 - c) *
              f *
              sinAlpha *
              (sigma +
                  c *
                      sinSigma *
                      (cos2SigmaM +
                          c * cosSigma * (-1.0 + 2.0 * cos2SigmaM * cos2SigmaM)));
      if ((lambda - lambdaPrev).abs() < 1e-12) {
        converged = true;
        break;
      }
    }

    if (!converged) {
      final deg = Qibla.qibla(Coordinates(latitude, longitude));
      return (
        bearingDeg: (deg + 360.0) % 360.0,
        distanceKm: _haversineDistanceKm(latitude, longitude),
      );
    }

    final uSq = cosSqAlpha * ((a * a - b * b) / (b * b));
    final capA = 1.0 +
        (uSq / 16384.0) *
            (4096.0 + uSq * (-768.0 + uSq * (320.0 - 175.0 * uSq)));
    final capB =
        (uSq / 1024.0) * (256.0 + uSq * (-128.0 + uSq * (74.0 - 47.0 * uSq)));
    final deltaSigma = capB *
        sinSigma *
        (cos2SigmaM +
            (capB / 4.0) *
                (cosSigma * (-1.0 + 2.0 * cos2SigmaM * cos2SigmaM) -
                    (capB / 6.0) *
                        cos2SigmaM *
                        (-3.0 + 4.0 * sinSigma * sinSigma) *
                        (-3.0 + 4.0 * cos2SigmaM * cos2SigmaM)));
    final distMeters = b * capA * (sigma - deltaSigma);
    final fwdAzRad = math.atan2(
      cosU2 * sinLambda,
      cosU1 * sinU2 - sinU1 * cosU2 * cosLambda,
    );
    final bearingDeg = (fwdAzRad * 180.0 / math.pi + 360.0) % 360.0;
    return (bearingDeg: bearingDeg, distanceKm: distMeters / 1000.0);
  }

  /// Exact WGS-84 clockwise bearing from True North to the Kaaba (0–360°).
  double qiblaBearing(double latitude, double longitude) {
    return _vincentyToKaaba(latitude, longitude).bearingDeg;
  }

  /// Exact WGS-84 ellipsoidal distance to the Kaaba in kilometers.
  double distanceToKaabaKm(double latitude, double longitude) {
    return _vincentyToKaaba(latitude, longitude).distanceKm;
  }

  /// Generates points along the initial geodesic ray toward the Kaaba for
  /// plotting a crisp zero-magnetic-error Qibla line on satellite maps.
  List<({double lat, double lng})> qiblaGeodesicRay(
    double latitude,
    double longitude, {
    double lengthMeters = 250,
    int steps = 8,
  }) {
    final bearingRad = _toRad(qiblaBearing(latitude, longitude));
    final lat1 = _toRad(latitude);
    final lng1 = _toRad(longitude);
    const earthRadiusM = 6371008.8;
    final pts = <({double lat, double lng})>[
      (lat: latitude, lng: longitude),
    ];
    for (var i = 1; i <= steps; i++) {
      final d = (lengthMeters * i / steps) / earthRadiusM;
      final sinLat2 = math.sin(lat1) * math.cos(d) +
          math.cos(lat1) * math.sin(d) * math.cos(bearingRad);
      final lat2 = math.asin(sinLat2.clamp(-1.0, 1.0));
      final lng2 = lng1 +
          math.atan2(
            math.sin(bearingRad) * math.sin(d) * math.cos(lat1),
            math.cos(d) - math.sin(lat1) * math.sin(lat2),
          );
      pts.add((
        lat: lat2 * 180.0 / math.pi,
        lng: lng2 * 180.0 / math.pi,
      ));
    }
    return pts;
  }

  double _haversineDistanceKm(double latitude, double longitude) {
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
