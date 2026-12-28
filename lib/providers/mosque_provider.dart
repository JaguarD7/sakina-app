import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../data/models/mosque_models.dart';
import '../services/mosque_service.dart';
import '../services/storage_service.dart';

class MosqueProvider extends ChangeNotifier {
  static const String _keyEnabled = 'mosque_auto_silent_enabled';
  static const String _keyRadius = 'mosque_auto_silent_radius';
  static const String _keyAction = 'mosque_auto_silent_action';
  static const String _keyCustomMosques = 'mosque_custom_places';
  static const String _keyDiscoveredMosques = 'mosque_discovered_places';

  final StorageService _storage;
  final MosqueService _service;

  bool _enabled = false;
  int _radiusMeters = MosqueGeofenceEvaluator.defaultRadiusMeters;
  MosqueSilentAction _actionMode = MosqueSilentAction.silent;
  List<MosquePlace> _customMosques = const [];
  List<MosquePlace> _discoveredMosques = const [];

  bool _hasDndPermission = false;
  bool _hasNotificationPermission = true;
  bool _isIgnoringBatteryOptimizations = true;
  bool _hasLocationPermission = false;
  bool _hasBackgroundLocationPermission = false;
  bool _isServiceRunning = false;
  bool _isSilencedBySakina = false;
  String? _activeMosqueName;
  double? _lastCheckAccuracy;
  int _lastCheckMs = 0;
  String? _nearestMosqueName;
  double? _nearestDistanceMeters;
  bool _isScanning = false;
  double? _userLat;
  double? _userLng;
  double? _lastScanLat;
  double? _lastScanLng;
  String? _lastError;

  MosqueProvider({
    required this._storage,
    MosqueService? service,
  }) : _service = service ?? MosqueService() {
    _loadFromStorage();
    unawaited(refreshStatus());
    if (_enabled) {
      unawaited(_syncNative());
    }
  }

  bool get isSupportedPlatform => _service.isSupportedPlatform;
  bool get isIos => _service.isIosSupported;
  bool get isAndroid => _service.isAndroidSupported;
  bool get enabled => _enabled;
  int get radiusMeters => _radiusMeters;
  MosqueSilentAction get actionMode => _actionMode;
  List<MosquePlace> get customMosques => List.unmodifiable(_customMosques);
  List<MosquePlace> get discoveredMosques =>
      List.unmodifiable(_discoveredMosques);

  List<MosquePlace> get allMosques {
    final combined = <MosquePlace>[..._customMosques, ..._discoveredMosques];
    if (_userLat != null && _userLng != null) {
      combined.sort((a, b) {
        final da = MosqueGeofenceEvaluator.distanceToMosqueMeters(
          _userLat!,
          _userLng!,
          a,
        );
        final db = MosqueGeofenceEvaluator.distanceToMosqueMeters(
          _userLat!,
          _userLng!,
          b,
        );
        return da.compareTo(db);
      });
    }
    return List.unmodifiable(combined);
  }

  bool get hasDndPermission => _hasDndPermission;
  bool get hasNotificationPermission => _hasNotificationPermission;
  bool get isIgnoringBatteryOptimizations => _isIgnoringBatteryOptimizations;
  bool get hasLocationPermission => _hasLocationPermission;
  bool get hasBackgroundLocationPermission => _hasBackgroundLocationPermission;
  bool get isServiceRunning => _isServiceRunning;
  bool get isSilencedBySakina => _isSilencedBySakina;
  String? get activeMosqueName => _activeMosqueName;
  double? get lastCheckAccuracy => _lastCheckAccuracy;
  int get lastCheckMs => _lastCheckMs;
  String? get nearestMosqueName => _nearestMosqueName;
  double? get nearestDistanceMeters => _nearestDistanceMeters;
  bool get isScanning => _isScanning;
  double? get userLat => _userLat;
  double? get userLng => _userLng;
  double? get lastScanLat => _lastScanLat;
  double? get lastScanLng => _lastScanLng;
  String? get lastError => _lastError;

  double? distanceTo(MosquePlace mosque) {
    if (_userLat == null || _userLng == null) return null;
    return MosqueGeofenceEvaluator.distanceToMosqueMeters(
      _userLat!,
      _userLng!,
      mosque,
    );
  }

  void _loadFromStorage() {
    final box = _storage.settingsBox;
    _enabled = (box.get(_keyEnabled) as bool?) ?? false;
    final rawRadius =
        (box.get(_keyRadius) as num?)?.toInt() ??
            MosqueGeofenceEvaluator.defaultRadiusMeters;
    _radiusMeters = rawRadius.clamp(
      MosqueGeofenceEvaluator.minRadiusMeters,
      MosqueGeofenceEvaluator.maxRadiusMeters,
    );
    _actionMode = MosqueSilentAction.fromString(box.get(_keyAction) as String?);
    _customMosques = _decodeMosqueList(box.get(_keyCustomMosques) as String?);
    _discoveredMosques =
        _decodeMosqueList(box.get(_keyDiscoveredMosques) as String?);
  }

  List<MosquePlace> _decodeMosqueList(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw);
      if (list is! List) return const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(MosquePlace.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _saveMosques() async {
    final box = _storage.settingsBox;
    await box.put(
      _keyCustomMosques,
      jsonEncode(_customMosques.map((m) => m.toJson()).toList()),
    );
    await box.put(
      _keyDiscoveredMosques,
      jsonEncode(_discoveredMosques.map((m) => m.toJson()).toList()),
    );
  }

  Future<void> _syncNative() async {
    if (!isSupportedPlatform) return;
    await _service.syncConfig(
      enabled: _enabled,
      radiusMeters: _radiusMeters,
      actionMode: _actionMode,
      mosques: [..._customMosques, ..._discoveredMosques],
    );
  }

  Future<void> refreshStatus() async {
    try {
      final perm = await Geolocator.checkPermission();
      _hasLocationPermission = perm == LocationPermission.always ||
          perm == LocationPermission.whileInUse;
      _hasBackgroundLocationPermission = perm == LocationPermission.always;
    } catch (_) {
      _hasLocationPermission = false;
      _hasBackgroundLocationPermission = false;
    }

    if (isSupportedPlatform) {
      final status = await _service.getStatus();
      _hasDndPermission = status.hasDndPermission;
      _hasNotificationPermission = status.hasNotificationPermission;
      _isIgnoringBatteryOptimizations = status.isIgnoringBatteryOptimizations;
      _isServiceRunning = status.isServiceRunning;
      _isSilencedBySakina = status.isSilencedBySakina;
      _activeMosqueName = status.activeMosqueName;
      _lastCheckAccuracy = status.lastCheckAccuracy;
      _lastCheckMs = status.lastCheckMs;
      _nearestMosqueName = status.nearestMosqueName;
      _nearestDistanceMeters = status.nearestDistanceMeters;
    }

    notifyListeners();
  }

  Future<Position?> _ensureCurrentPosition() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        _lastError = 'gps_disabled';
        return null;
      }

      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      _hasLocationPermission = perm == LocationPermission.always ||
          perm == LocationPermission.whileInUse;
      _hasBackgroundLocationPermission = perm == LocationPermission.always;
      if (!_hasLocationPermission) {
        _lastError = 'location_denied';
        return null;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
          timeLimit: Duration(seconds: 12),
        ),
      );
      _userLat = pos.latitude;
      _userLng = pos.longitude;
      return pos;
    } catch (_) {
      _lastError = 'location_error';
      return null;
    }
  }

  Future<bool> scanNearbyMosques({bool isArabic = true}) async {
    if (_isScanning) return false;
    _isScanning = true;
    _lastError = null;
    notifyListeners();

    try {
      final pos = await _ensureCurrentPosition();
      if (pos == null) {
        return false;
      }

      final found = await _service.fetchNearbyMosques(
        latitude: pos.latitude,
        longitude: pos.longitude,
        searchRadiusMeters: 3000,
      );

      _lastScanLat = pos.latitude;
      _lastScanLng = pos.longitude;

      if (found.isEmpty) {
        _lastError = 'no_mosques_found';
        return false;
      }

      _discoveredMosques = found;
      await _saveMosques();
      await _syncNative();
      return true;
    } catch (_) {
      _lastError = 'scan_error';
      return false;
    } finally {
      _isScanning = false;
      notifyListeners();
    }
  }

  /// Scans mosques around any panned map center without overwriting user GPS coordinates.
  Future<bool> scanAreaMosques({
    required double latitude,
    required double longitude,
    int searchRadiusMeters = 3000,
  }) async {
    if (_isScanning) return false;
    _isScanning = true;
    _lastError = null;
    notifyListeners();

    try {
      final found = await _service.fetchNearbyMosques(
        latitude: latitude,
        longitude: longitude,
        searchRadiusMeters: searchRadiusMeters,
      );

      _lastScanLat = latitude;
      _lastScanLng = longitude;

      if (found.isEmpty) {
        _lastError = 'no_mosques_found';
        return false;
      }

      final sortLat = _userLat ?? latitude;
      final sortLng = _userLng ?? longitude;
      _discoveredMosques = MosqueService.mergeAndDeduplicateMosques(
        found,
        _discoveredMosques,
        sortLat,
        sortLng,
      );
      await _saveMosques();
      await _syncNative();
      return true;
    } catch (_) {
      _lastError = 'scan_error';
      return false;
    } finally {
      _isScanning = false;
      notifyListeners();
    }
  }

  Future<void> setEnabled(bool value) async {
    _lastError = null;
    if (value && isSupportedPlatform) {
      await _ensureCurrentPosition();
    }
    _enabled = value;
    await _storage.settingsBox.put(_keyEnabled, _enabled);
    await _syncNative();
    await refreshStatus();
  }

  Future<void> setRadius(int meters) async {
    final safe = meters.clamp(
      MosqueGeofenceEvaluator.minRadiusMeters,
      MosqueGeofenceEvaluator.maxRadiusMeters,
    );
    _radiusMeters = safe;
    await _storage.settingsBox.put(_keyRadius, safe);
    await _syncNative();
    notifyListeners();
  }

  Future<void> setSilentAction(MosqueSilentAction action) async {
    _actionMode = action;
    await _storage.settingsBox.put(_keyAction, action.value);
    await _syncNative();
    notifyListeners();
  }

  Future<MosquePlace> saveCustomMosque(MosquePlace mosque) async {
    final existingIdx = _customMosques.indexWhere((m) => m.id == mosque.id);
    if (existingIdx >= 0) {
      final updated = [..._customMosques];
      updated[existingIdx] = mosque;
      _customMosques = updated;
    } else {
      _customMosques = [mosque, ..._customMosques];
    }
    await _saveMosques();
    await _syncNative();
    notifyListeners();
    return mosque;
  }

  Future<bool> addCurrentLocationAsMosque(String nameAr) async {
    final trimmed = nameAr.trim();
    if (trimmed.isEmpty) return false;
    _lastError = null;
    notifyListeners();

    final pos = await _ensureCurrentPosition();
    if (pos == null) {
      notifyListeners();
      return false;
    }

    final custom = MosquePlace(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      nameAr: trimmed,
      nameEn: trimmed,
      latitude: pos.latitude,
      longitude: pos.longitude,
      isCustom: true,
      source: 'custom',
    );
    await saveCustomMosque(custom);
    return true;
  }

  Future<void> removeCustomMosque(String id) async {
    _customMosques = _customMosques.where((m) => m.id != id).toList();
    await _saveMosques();
    await _syncNative();
    notifyListeners();
  }

  Future<bool> openInGoogleMaps(MosquePlace mosque, {bool isArabic = true}) {
    return _service.openInGoogleMaps(
      mosque.latitude,
      mosque.longitude,
      mosque.displayName(isArabic: isArabic),
    );
  }

  Future<bool> testToggleSilent({required bool isArabic}) async {
    if (!isSupportedPlatform) return false;
    if (_isSilencedBySakina) {
      return restoreSoundNow();
    }
    final ok = await _service.enterSilentNow(
      mosqueName: isArabic ? 'تجربة وضع المسجد' : 'Mosque Mode Test',
      actionMode: _actionMode,
    );
    await refreshStatus();
    return ok;
  }

  Future<bool> restoreSoundNow() async {
    if (!isSupportedPlatform) return false;
    final ok = await _service.restoreSoundNow();
    await refreshStatus();
    return ok;
  }

  Future<bool> checkNow() async {
    if (!isSupportedPlatform) return false;
    final ok = await _service.checkNow();
    await Future<void>.delayed(const Duration(milliseconds: 600));
    await refreshStatus();
    return ok;
  }

  Future<void> openDndSettings() async {
    await _service.openDndSettings();
  }

  Future<void> openNotificationSettings() async {
    await _service.openNotificationSettings();
  }

  Future<void> requestIgnoreBatteryOptimizations() async {
    await _service.requestIgnoreBatteryOptimizations();
  }

  Future<void> openAppSettings() async {
    await _service.openAppSettings();
  }
}
