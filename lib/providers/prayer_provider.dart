import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/utils/arabic_utils.dart';
import '../data/models/prayer_models.dart';
import '../services/hijri_service.dart';
import '../services/location_service.dart';
import '../services/notification_service.dart';
import '../services/prayer_service.dart';
import '../services/storage_service.dart';
import '../services/widget_sync_service.dart';
import 'settings_provider.dart';

class PrayerProvider extends ChangeNotifier {
  final StorageService _storage;
  final PrayerService _prayerService;
  final LocationService _locationService;
  final NotificationService _notificationService;
  final WidgetSyncService _widgetSyncService;
  final SettingsProvider _settings;
  void Function(PrayerName prayer, MuezzinVoice muezzin)? onPrayerTimeReached;

  double _latitude = CityOption.defaultCity.latitude;
  double _longitude = CityOption.defaultCity.longitude;
  String _cityNameAr = CityOption.defaultCity.nameAr;
  String _cityNameEn = CityOption.defaultCity.nameEn;
  bool _isGpsLocation = false;
  bool _isRefreshing = false;

  late DayPrayerSchedule _schedule;
  DateTime _now = DateTime.now();
  Timer? _ticker;
  int _lastSyncedMinute = -1;
  String? _triggeredPrayerKey;

  PrayerProvider({
    required this._storage,
    required this._prayerService,
    required this._locationService,
    required this._notificationService,
    required this._widgetSyncService,
    required this._settings,
    this.onPrayerTimeReached,
  }) {
    _loadSavedLocation();
    unawaited(_notificationService.requestPermissions());
    _initSchedule();
    _startTicker();
  }

  double get latitude => _latitude;
  double get longitude => _longitude;
  String get cityNameAr => _cityNameAr;
  String get cityNameEn => _cityNameEn;
  String cityName({required bool isArabic}) => isArabic ? _cityNameAr : _cityNameEn;
  bool get isGpsLocation => _isGpsLocation;
  bool get isRefreshing => _isRefreshing;
  DayPrayerSchedule get schedule => _schedule;
  DateTime get now => _now;

  PrayerTimeEntry get nextPrayer => _schedule.nextPrayerFrom(_now);
  Duration get remainingToNext {
    final diff = nextPrayer.time.difference(_now);
    return diff.isNegative ? Duration.zero : diff;
  }

  double get progressToNext => _schedule.progressToNext(_now);
  double get qiblaBearing => _prayerService.qiblaBearing(_latitude, _longitude);
  double get distanceToKaabaKm =>
      _prayerService.distanceToKaabaKm(_latitude, _longitude);

  String hijriDateFormatted({required bool isArabic}) =>
      HijriService.formatHijri(
        _now,
        offsetDays: _settings.hijriOffsetDays,
        isArabic: isArabic,
      );

  String gregorianDateFormatted({required bool isArabic}) =>
      ArabicUtils.formatGregorianDate(_now, isArabic: isArabic);

  void _loadSavedLocation() {
    final box = _storage.settingsBox;
    _latitude = (box.get('lat', defaultValue: CityOption.defaultCity.latitude) as num)
        .toDouble();
    _longitude = (box.get('lng', defaultValue: CityOption.defaultCity.longitude) as num)
        .toDouble();
    _cityNameAr = box.get('cityAr', defaultValue: CityOption.defaultCity.nameAr) as String;
    _cityNameEn = box.get('cityEn', defaultValue: CityOption.defaultCity.nameEn) as String;
    _isGpsLocation = box.get('isGps', defaultValue: false) as bool;
  }

  String _cacheKey(DateTime date) {
    final d = '${date.year}-${date.month}-${date.day}';
    return 'v2|$d|${_latitude.toStringAsFixed(2)}|${_longitude.toStringAsFixed(2)}|${_settings.calculationMethod.id}';
  }

  void _initSchedule() {
    final cached = _storage.prayerCacheBox.get(_cacheKey(_now));
    if (cached != null) {
      try {
        _schedule = DayPrayerSchedule.fromJson(
          jsonDecode(cached) as Map<String, dynamic>,
        );
      } catch (_) {
        _schedule = _computeOffline();
      }
    } else {
      _schedule = _computeOffline();
    }
    _syncWidgetAndAlerts(rescheduleAlerts: true);
    // Refresh from official Umm Al-Qura / AlAdhan API silently in background.
    unawaited(_refreshFromApi());
  }

  DayPrayerSchedule _computeOffline() {
    return _prayerService.calculateOffline(
      date: _now,
      latitude: _latitude,
      longitude: _longitude,
      method: _settings.calculationMethod,
    );
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      final current = DateTime.now();
      final dayChanged = current.day != _now.day ||
          current.month != _now.month ||
          current.year != _now.year;
      _now = current;

      if (dayChanged) {
        _triggeredPrayerKey = null;
        final cached = _storage.prayerCacheBox.get(_cacheKey(_now));
        if (cached != null) {
          try {
            _schedule = DayPrayerSchedule.fromJson(
              jsonDecode(cached) as Map<String, dynamic>,
            );
          } catch (_) {
            _schedule = _computeOffline();
          }
        } else {
          _schedule = _computeOffline();
        }
        _syncWidgetAndAlerts(rescheduleAlerts: true);
        unawaited(_refreshFromApi());
      } else if (current.minute != _lastSyncedMinute) {
        _lastSyncedMinute = current.minute;
        unawaited(syncWidgetNow());
      }

      _checkPrayerArrival(current);
      notifyListeners();
    });
  }

  void _checkPrayerArrival(DateTime current) {
    for (final entry in _schedule.entries) {
      if (!entry.name.isObligatory) continue;
      final diffSec = current.difference(entry.time).inSeconds;
      if (diffSec >= 0 && diffSec <= 20) {
        final key =
            '${current.year}-${current.month}-${current.day}_${entry.name.name}';
        if (_triggeredPrayerKey == key) return;
        _triggeredPrayerKey = key;
        final mode = _settings.alertModeFor(entry.name);
        if (mode == PrayerAlertMode.adhan) {
          onPrayerTimeReached?.call(
            entry.name,
            _settings.effectiveMuezzinFor(entry.name),
          );
        }
        return;
      }
    }
  }

  Future<void> _refreshFromApi() async {
    final schedules = await _prayerService.fetchOnlineSchedules(
      date: _now,
      latitude: _latitude,
      longitude: _longitude,
      method: _settings.calculationMethod,
    );
    if (schedules.isEmpty) return;

    DayPrayerSchedule? todaySchedule;
    for (final s in schedules) {
      await _storage.prayerCacheBox.put(
        _cacheKey(s.date),
        jsonEncode(s.toJson()),
      );
      if (s.date.year == _now.year &&
          s.date.month == _now.month &&
          s.date.day == _now.day) {
        todaySchedule = s;
      }
    }

    if (todaySchedule != null) {
      _schedule = todaySchedule;
      await _syncWidgetAndAlerts(rescheduleAlerts: true);
      notifyListeners();
    }
  }

  Future<bool> refreshLocationWithGps() async {
    _isRefreshing = true;
    notifyListeners();
    final resolved = await _locationService.detectCurrentLocation();
    _isRefreshing = false;

    if (resolved == null) {
      notifyListeners();
      return false;
    }

    _latitude = resolved.latitude;
    _longitude = resolved.longitude;
    _cityNameAr = resolved.cityNameAr;
    _cityNameEn = resolved.cityNameEn;
    _isGpsLocation = true;

    await _persistLocation();
    _schedule = _computeOffline();
    notifyListeners();
    await _syncWidgetAndAlerts(rescheduleAlerts: true);
    await _refreshFromApi();
    return true;
  }

  Future<void> selectCity(CityOption city) async {
    _latitude = city.latitude;
    _longitude = city.longitude;
    _cityNameAr = city.nameAr;
    _cityNameEn = city.nameEn;
    _isGpsLocation = false;
    await _persistLocation();
    _schedule = _computeOffline();
    notifyListeners();
    await _syncWidgetAndAlerts(rescheduleAlerts: true);
    await _refreshFromApi();
  }

  Future<void> onSettingsChanged() async {
    _schedule = _computeOffline();
    notifyListeners();
    await _syncWidgetAndAlerts(rescheduleAlerts: true);
    await _refreshFromApi();
  }

  Future<void> _persistLocation() async {
    final box = _storage.settingsBox;
    await Future.wait([
      box.put('lat', _latitude),
      box.put('lng', _longitude),
      box.put('cityAr', _cityNameAr),
      box.put('cityEn', _cityNameEn),
      box.put('isGps', _isGpsLocation),
    ]);
  }

  Future<void> _syncWidgetAndAlerts({required bool rescheduleAlerts}) async {
    await syncWidgetNow();
    if (rescheduleAlerts) {
      await _notificationService.schedulePrayerAlerts(
        schedule: _schedule,
        modes: _settings.alertModes,
        muezzinForPrayer: _settings.effectiveMuezzinFor,
        isArabic: _settings.isArabic,
      );
    }
  }

  Future<void> syncWidgetNow() async {
    _lastSyncedMinute = _now.minute;
    await _widgetSyncService.syncNextPrayer(
      schedule: _schedule,
      hijriDate: hijriDateFormatted(isArabic: _settings.isArabic),
      gregorianDate: gregorianDateFormatted(isArabic: _settings.isArabic),
      cityName: cityName(isArabic: _settings.isArabic),
      isArabic: _settings.isArabic,
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}
