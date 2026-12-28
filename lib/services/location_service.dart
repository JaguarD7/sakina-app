import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

class ResolvedLocation {
  final double latitude;
  final double longitude;
  final double altitude;
  final double? accuracyMeters;
  final String cityNameAr;
  final String cityNameEn;
  final bool fromGps;

  const ResolvedLocation({
    required this.latitude,
    required this.longitude,
    this.altitude = 0.0,
    this.accuracyMeters,
    required this.cityNameAr,
    required this.cityNameEn,
    this.fromGps = false,
  });
}

class LocationService {
  Future<ResolvedLocation?> detectCurrentLocation({
    bool requestPermissionIfDenied = true,
  }) async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        if (!requestPermissionIfDenied) return null;
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return null;
      }
      if (permission == LocationPermission.deniedForever) return null;

      Position pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.best,
            timeLimit: Duration(seconds: 12),
          ),
        );
      } catch (_) {
        pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 10),
          ),
        );
      }

      final names = await reverseGeocode(pos.latitude, pos.longitude);
      return ResolvedLocation(
        latitude: pos.latitude,
        longitude: pos.longitude,
        altitude: pos.altitude,
        accuracyMeters: pos.accuracy,
        cityNameAr: names.ar,
        cityNameEn: names.en,
        fromGps: true,
      );
    } catch (_) {
      return null;
    }
  }

  /// Streams high-accuracy GPS position updates as the user travels.
  Stream<Position> watchHighAccuracyPosition({
    int distanceFilterMeters = 10,
  }) {
    try {
      return Geolocator.getPositionStream(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.best,
          distanceFilter: distanceFilterMeters,
        ),
      );
    } catch (_) {
      return const Stream.empty();
    }
  }

  /// Resolves Arabic and English city/region names for any coordinates,
  /// falling back to BigDataCloud reverse-geocode when native Geocoder is unavailable.
  Future<({String ar, String en})> reverseGeocode(
    double lat,
    double lng,
  ) async {
    String cityAr = 'موقعي الحالي';
    String cityEn = 'Current Location';

    if (!kIsWeb) {
      try {
        final placemarksAr = await Geocoding(locale: const Locale('ar'))
            .placemarkFromCoordinates(lat, lng);
        if (placemarksAr.isNotEmpty) {
          final p = placemarksAr.first;
          final picked = (p.locality?.isNotEmpty == true
                  ? p.locality
                  : (p.subAdministrativeArea?.isNotEmpty == true
                      ? p.subAdministrativeArea
                      : p.administrativeArea))
              ?.trim();
          if (picked != null && picked.isNotEmpty) cityAr = picked;
        }
      } catch (_) {}

      try {
        final placemarksEn = await Geocoding(locale: const Locale('en'))
            .placemarkFromCoordinates(lat, lng);
        if (placemarksEn.isNotEmpty) {
          final p = placemarksEn.first;
          final picked = (p.locality?.isNotEmpty == true
                  ? p.locality
                  : (p.subAdministrativeArea?.isNotEmpty == true
                      ? p.subAdministrativeArea
                      : p.administrativeArea))
              ?.trim();
          if (picked != null && picked.isNotEmpty) cityEn = picked;
        }
      } catch (_) {}
    }

    if (cityAr == 'موقعي الحالي') {
      cityAr = await _reverseGeocodeWeb(lat, lng, 'ar') ?? cityAr;
    }
    if (cityEn == 'Current Location') {
      cityEn = await _reverseGeocodeWeb(lat, lng, 'en') ?? cityEn;
    }

    return (ar: cityAr, en: cityEn);
  }

  Future<String?> _reverseGeocodeWeb(
    double lat,
    double lng,
    String lang,
  ) async {
    try {
      final url = Uri.parse(
        'https://api.bigdatacloud.net/data/reverse-geocode-client'
        '?latitude=$lat&longitude=$lng&localityLanguage=$lang',
      );
      final resp = await http.get(url).timeout(const Duration(seconds: 6));
      if (resp.statusCode != 200) return null;
      final data =
          jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
      final city = (data['city'] as String?)?.trim();
      final locality = (data['locality'] as String?)?.trim();
      final admin = (data['principalSubdivision'] as String?)?.trim();
      if (city != null && city.isNotEmpty) return city;
      if (locality != null && locality.isNotEmpty) return locality;
      if (admin != null && admin.isNotEmpty) return admin;
      return null;
    } catch (_) {
      return null;
    }
  }
}
