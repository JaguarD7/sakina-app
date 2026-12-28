import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../data/models/prayer_models.dart';
import '../data/models/quran_models.dart';
import '../services/storage_service.dart';

class SettingsProvider extends ChangeNotifier {
  final StorageService _storage;

  String _languageCode = 'ar';
  String _calculationMethodId = 'umm_al_qura';
  int _hijriOffsetDays = 0;
  String _qariId = QariVoice.defaultId;
  String _muezzinId = MuezzinVoice.defaultMainId;
  String _fajrMuezzinId = MuezzinVoice.defaultFajrId;
  bool _useDedicatedFajrAdhan = true;
  double _quranFontSize = 25;
  bool _isDarkMode = false;
  AppThemeStyle _themeStyle = AppThemeStyle.emerald;
  Set<String> _favoriteMuezzinIds = {};
  Set<String> _favoriteQariIds = {};
  bool _tasbihSoundEnabled = true;
  bool _tasbihHapticsEnabled = true;
  bool _hourlyAthkarEnabled = true;
  int _athkarIntervalHours = 1;
  bool _hourlyHadithEnabled = true;
  int _hadithIntervalHours = 1;
  bool _lockScreenPrayerWidgetEnabled = true;
  bool _fridayKahfReminder = true;
  bool _nightlyMulkReminder = false;
  bool _lastThirdReminder = false;
  bool _monThuFastingReminder = false;
  final Map<PrayerName, PrayerAlertMode> _alertModes = {
    PrayerName.fajr: PrayerAlertMode.adhan,
    PrayerName.sunrise: PrayerAlertMode.silent,
    PrayerName.dhuhr: PrayerAlertMode.adhan,
    PrayerName.asr: PrayerAlertMode.adhan,
    PrayerName.maghrib: PrayerAlertMode.adhan,
    PrayerName.isha: PrayerAlertMode.adhan,
  };

  SettingsProvider(this._storage) {
    _load();
  }

  void _load() {
    final box = _storage.settingsBox;
    _languageCode = box.get('languageCode', defaultValue: 'ar') as String;
    _calculationMethodId =
        box.get('calculationMethodId', defaultValue: 'umm_al_qura') as String;
    _hijriOffsetDays = (box.get('hijriOffsetDays', defaultValue: 0) as int).clamp(-2, 2);
    _qariId = box.get('qariId', defaultValue: QariVoice.defaultId) as String;
    _muezzinId =
        box.get('muezzinId', defaultValue: MuezzinVoice.defaultMainId) as String;
    _fajrMuezzinId = box.get(
      'fajrMuezzinId',
      defaultValue: MuezzinVoice.defaultFajrId,
    ) as String;
    _useDedicatedFajrAdhan =
        box.get('useDedicatedFajrAdhan', defaultValue: true) as bool;
    _quranFontSize =
        (box.get('quranFontSize', defaultValue: 25.0) as num).toDouble().clamp(18, 38);
    _isDarkMode = box.get(
      'isDarkMode',
      defaultValue: box.get('quranNightMode', defaultValue: false),
    ) as bool;
    _themeStyle =
        AppThemeStyleX.fromId(box.get('appThemeStyle') as String?);
    final rawFavM = box.get('favoriteMuezzinIds');
    if (rawFavM is List) {
      _favoriteMuezzinIds = rawFavM.map((e) => e.toString()).toSet();
    }
    final rawFavQ = box.get('favoriteQariIds');
    if (rawFavQ is List) {
      _favoriteQariIds = rawFavQ.map((e) => e.toString()).toSet();
    }
    _tasbihSoundEnabled = box.get('tasbihSoundEnabled', defaultValue: true) as bool;
    _tasbihHapticsEnabled = box.get('tasbihHapticsEnabled', defaultValue: true) as bool;
    _hourlyAthkarEnabled = box.get('hourlyAthkarEnabled', defaultValue: true) as bool;
    _athkarIntervalHours =
        (box.get('athkarIntervalHours', defaultValue: 1) as int).clamp(1, 4);
    _hourlyHadithEnabled = box.get('hourlyHadithEnabled', defaultValue: true) as bool;
    _hadithIntervalHours =
        (box.get('hadithIntervalHours', defaultValue: 1) as int).clamp(1, 4);
    _lockScreenPrayerWidgetEnabled =
        box.get('lockScreenPrayerWidgetEnabled', defaultValue: true) as bool;
    _fridayKahfReminder =
        box.get('fridayKahfReminder', defaultValue: true) as bool;
    _nightlyMulkReminder =
        box.get('nightlyMulkReminder', defaultValue: false) as bool;
    _lastThirdReminder =
        box.get('lastThirdReminder', defaultValue: false) as bool;
    _monThuFastingReminder =
        box.get('monThuFastingReminder', defaultValue: false) as bool;

    for (final p in PrayerName.values) {
      final raw = box.get('alert_${p.name}') as String?;
      if (raw != null) {
        _alertModes[p] = PrayerAlertModeX.fromName(raw);
      }
    }
  }

  String get languageCode => _languageCode;
  bool get isArabic => _languageCode == 'ar';
  Locale get locale => Locale(_languageCode);
  CalculationMethodOption get calculationMethod =>
      CalculationMethodOption.byId(_calculationMethodId);
  int get hijriOffsetDays => _hijriOffsetDays;
  QariVoice get qari => QariVoice.byId(_qariId);
  MuezzinVoice get muezzin => MuezzinVoice.byId(_muezzinId);
  MuezzinVoice get fajrMuezzin => MuezzinVoice.byId(_fajrMuezzinId);
  bool get useDedicatedFajrAdhan => _useDedicatedFajrAdhan;
  double get quranFontSize => _quranFontSize;
  bool get isDarkMode => _isDarkMode;
  bool get quranNightMode => _isDarkMode;
  AppThemeStyle get themeStyle => _themeStyle;
  Set<String> get favoriteMuezzinIds => Set.unmodifiable(_favoriteMuezzinIds);
  Set<String> get favoriteQariIds => Set.unmodifiable(_favoriteQariIds);
  bool isFavoriteMuezzin(String id) => _favoriteMuezzinIds.contains(id);
  bool isFavoriteQari(String id) => _favoriteQariIds.contains(id);
  bool get tasbihSoundEnabled => _tasbihSoundEnabled;
  bool get tasbihHapticsEnabled => _tasbihHapticsEnabled;
  bool get hourlyAthkarEnabled => _hourlyAthkarEnabled;
  int get athkarIntervalHours => _athkarIntervalHours;
  bool get hourlyHadithEnabled => _hourlyHadithEnabled;
  int get hadithIntervalHours => _hadithIntervalHours;
  bool get lockScreenPrayerWidgetEnabled => _lockScreenPrayerWidgetEnabled;
  bool get fridayKahfReminder => _fridayKahfReminder;
  bool get nightlyMulkReminder => _nightlyMulkReminder;
  bool get lastThirdReminder => _lastThirdReminder;
  bool get monThuFastingReminder => _monThuFastingReminder;
  Map<PrayerName, PrayerAlertMode> get alertModes => Map.unmodifiable(_alertModes);

  MuezzinVoice effectiveMuezzinFor(PrayerName prayer) {
    if (prayer == PrayerName.fajr && _useDedicatedFajrAdhan) {
      return fajrMuezzin;
    }
    return muezzin;
  }

  PrayerAlertMode alertModeFor(PrayerName prayer) =>
      _alertModes[prayer] ?? PrayerAlertMode.notification;

  Future<void> setLanguage(String code) async {
    if (_languageCode == code) return;
    _languageCode = code;
    await _storage.settingsBox.put('languageCode', code);
    notifyListeners();
  }

  Future<void> setCalculationMethod(String methodId) async {
    if (_calculationMethodId == methodId) return;
    _calculationMethodId = methodId;
    await _storage.settingsBox.put('calculationMethodId', methodId);
    notifyListeners();
  }

  Future<void> setHijriOffset(int days) async {
    final clamped = days.clamp(-2, 2);
    if (_hijriOffsetDays == clamped) return;
    _hijriOffsetDays = clamped;
    await _storage.settingsBox.put('hijriOffsetDays', clamped);
    notifyListeners();
  }

  Future<void> setQari(String qariId) async {
    if (_qariId == qariId) return;
    _qariId = qariId;
    await _storage.settingsBox.put('qariId', qariId);
    notifyListeners();
  }

  Future<void> setMuezzin(String muezzinId) async {
    if (_muezzinId == muezzinId) return;
    _muezzinId = muezzinId;
    await _storage.settingsBox.put('muezzinId', muezzinId);
    notifyListeners();
  }

  Future<void> setFajrMuezzin(String muezzinId) async {
    if (_fajrMuezzinId == muezzinId) return;
    _fajrMuezzinId = muezzinId;
    await _storage.settingsBox.put('fajrMuezzinId', muezzinId);
    notifyListeners();
  }

  Future<void> setUseDedicatedFajrAdhan(bool enabled) async {
    if (_useDedicatedFajrAdhan == enabled) return;
    _useDedicatedFajrAdhan = enabled;
    await _storage.settingsBox.put('useDedicatedFajrAdhan', enabled);
    notifyListeners();
  }

  Future<void> setQuranFontSize(double size) async {
    final clamped = size.clamp(18.0, 38.0);
    _quranFontSize = clamped;
    await _storage.settingsBox.put('quranFontSize', clamped);
    notifyListeners();
  }

  Future<void> setDarkMode(bool enabled) async {
    if (_isDarkMode == enabled) return;
    _isDarkMode = enabled;
    await Future.wait([
      _storage.settingsBox.put('isDarkMode', enabled),
      _storage.settingsBox.put('quranNightMode', enabled),
    ]);
    notifyListeners();
  }

  Future<void> toggleDarkMode() => setDarkMode(!_isDarkMode);

  Future<void> toggleQuranNightMode() => toggleDarkMode();

  Future<void> setThemeStyle(AppThemeStyle style) async {
    if (_themeStyle == style) return;
    _themeStyle = style;
    await _storage.settingsBox.put('appThemeStyle', style.id);
    notifyListeners();
  }

  Future<void> toggleFavoriteMuezzin(String id) async {
    if (!_favoriteMuezzinIds.remove(id)) {
      _favoriteMuezzinIds.add(id);
    }
    final sorted = _favoriteMuezzinIds.toList()..sort();
    await _storage.settingsBox.put('favoriteMuezzinIds', sorted);
    notifyListeners();
  }

  Future<void> toggleFavoriteQari(String id) async {
    if (!_favoriteQariIds.remove(id)) {
      _favoriteQariIds.add(id);
    }
    final sorted = _favoriteQariIds.toList()..sort();
    await _storage.settingsBox.put('favoriteQariIds', sorted);
    notifyListeners();
  }

  Future<void> setTasbihSound(bool enabled) async {
    _tasbihSoundEnabled = enabled;
    await _storage.settingsBox.put('tasbihSoundEnabled', enabled);
    notifyListeners();
  }

  Future<void> setTasbihHaptics(bool enabled) async {
    _tasbihHapticsEnabled = enabled;
    await _storage.settingsBox.put('tasbihHapticsEnabled', enabled);
    notifyListeners();
  }

  Future<void> setHourlyAthkarEnabled(bool enabled) async {
    _hourlyAthkarEnabled = enabled;
    await _storage.settingsBox.put('hourlyAthkarEnabled', enabled);
    notifyListeners();
  }

  Future<void> setAthkarIntervalHours(int hours) async {
    final clamped = hours.clamp(1, 4);
    _athkarIntervalHours = clamped;
    await _storage.settingsBox.put('athkarIntervalHours', clamped);
    notifyListeners();
  }

  Future<void> setHourlyHadithEnabled(bool enabled) async {
    _hourlyHadithEnabled = enabled;
    await _storage.settingsBox.put('hourlyHadithEnabled', enabled);
    notifyListeners();
  }

  Future<void> setHadithIntervalHours(int hours) async {
    final clamped = hours.clamp(1, 4);
    _hadithIntervalHours = clamped;
    await _storage.settingsBox.put('hadithIntervalHours', clamped);
    notifyListeners();
  }

  Future<void> setLockScreenPrayerWidgetEnabled(bool enabled) async {
    _lockScreenPrayerWidgetEnabled = enabled;
    await _storage.settingsBox.put('lockScreenPrayerWidgetEnabled', enabled);
    notifyListeners();
  }

  Future<void> setFridayKahfReminder(bool enabled) async {
    _fridayKahfReminder = enabled;
    await _storage.settingsBox.put('fridayKahfReminder', enabled);
    notifyListeners();
  }

  Future<void> setNightlyMulkReminder(bool enabled) async {
    _nightlyMulkReminder = enabled;
    await _storage.settingsBox.put('nightlyMulkReminder', enabled);
    notifyListeners();
  }

  Future<void> setLastThirdReminder(bool enabled) async {
    _lastThirdReminder = enabled;
    await _storage.settingsBox.put('lastThirdReminder', enabled);
    notifyListeners();
  }

  Future<void> setMonThuFastingReminder(bool enabled) async {
    _monThuFastingReminder = enabled;
    await _storage.settingsBox.put('monThuFastingReminder', enabled);
    notifyListeners();
  }

  Future<void> setAlertMode(PrayerName prayer, PrayerAlertMode mode) async {
    _alertModes[prayer] = mode;
    await _storage.settingsBox.put('alert_${prayer.name}', mode.name);
    notifyListeners();
  }
}
