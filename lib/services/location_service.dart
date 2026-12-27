import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

class ResolvedLocation {
  final double latitude;
  final double longitude;
  final String cityNameAr;
  final String cityNameEn;
  final bool fromGps;

  const ResolvedLocation({
    required this.latitude,
    required this.longitude,
    required this.cityNameAr,
    required this.cityNameEn,
    this.fromGps = false,
  });
}

class LocationService {
  Future<ResolvedLocation?> detectCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return null;
      }
      if (permission == LocationPermission.deniedForever) return null;

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );

      String cityAr = 'موقعي الحالي';
      String cityEn = 'Current Location';

      if (kIsWeb) {
        cityAr = await _reverseGeocodeWeb(pos.latitude, pos.longitude, 'ar') ?? cityAr;
        cityEn = await _reverseGeocodeWeb(pos.latitude, pos.longitude, 'en') ?? cityEn;
      } else {
        try {
          final placemarksAr = await Geocoding(locale: const Locale('ar'))
              .placemarkFromCoordinates(pos.latitude, pos.longitude);
          if (placemarksAr.isNotEmpty) {
            final p = placemarksAr.first;
            cityAr = (p.locality?.isNotEmpty == true
                    ? p.locality
                    : p.administrativeArea) ??
                cityAr;
          }
        } catch (_) {}

        try {
          final placemarksEn = await Geocoding(locale: const Locale('en'))
              .placemarkFromCoordinates(pos.latitude, pos.longitude);
          if (placemarksEn.isNotEmpty) {
            final p = placemarksEn.first;
            cityEn = (p.locality?.isNotEmpty == true
                    ? p.locality
                    : p.administrativeArea) ??
                cityEn;
          }
        } catch (_) {}
      }

      return ResolvedLocation(
        latitude: pos.latitude,
        longitude: pos.longitude,
        cityNameAr: cityAr,
        cityNameEn: cityEn,
        fromGps: true,
      );
    } catch (_) {
      return null;
    }
  }

  Future<String?> _reverseGeocodeWeb(double lat, double lng, String lang) async {
    try {
      final url = Uri.parse(
        'https://api.bigdatacloud.net/data/reverse-geocode-client'
        '?latitude=$lat&longitude=$lng&localityLanguage=$lang',
      );
      final resp = await http.get(url).timeout(const Duration(seconds: 6));
      if (resp.statusCode != 200) return null;
      final data = jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
      final city = data['city'] as String?;
      final locality = data['locality'] as String?;
      final admin = data['principalSubdivision'] as String?;
      return (city?.isNotEmpty == true)
          ? city
          : (locality?.isNotEmpty == true ? locality : admin);
    } catch (_) {
      return null;
    }
  }
}
