import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../data/models/spiritual_models.dart';
import '../services/storage_service.dart';

/// Persists Khatmah progress, private daily worship logs, Ruqyah counts,
/// favorite Hadiths, and optional Ramadan preview mode locally on-device via Hive.
class SpiritualProvider extends ChangeNotifier {
  static const String _keyKhatmah = 'spiritual_khatmah_plan_v1';
  static const String _keyWorshipLogs = 'spiritual_worship_logs_v1';
  static const String _keyRuqyahCounts = 'spiritual_ruqyah_counts_v1';
  static const String _keyFavHadiths = 'spiritual_fav_hadiths_v1';
  static const String _keyRamadanPreview = 'spiritual_ramadan_preview_v1';

  final StorageService _storage;

  KhatmahPlan _khatmahPlan = KhatmahPlan(startDate: DateTime.now());
  final Map<String, DailyWorshipLog> _logs = {};
  final Map<String, int> _ruqyahCounts = {};
  final Set<String> _favoriteHadithIds = {};
  String _ruqyahDateKey = '';
  bool _ramadanPreviewEnabled = false;

  SpiritualProvider(this._storage) {
    _load();
  }

  static String dateKeyFor(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  KhatmahPlan get khatmahPlan => _khatmahPlan;
  bool get ramadanPreviewEnabled => _ramadanPreviewEnabled;
  Set<String> get favoriteHadithIds => Set.unmodifiable(_favoriteHadithIds);

  bool isHadithFavorite(String id) => _favoriteHadithIds.contains(id);

  DailyWorshipLog logForDate(DateTime date) {
    final key = dateKeyFor(date);
    return _logs[key] ?? DailyWorshipLog(dateKey: key);
  }

  DailyWorshipLog get todayLog => logForDate(DateTime.now());

  List<DailyWorshipLog> get last7DaysLogs {
    final now = DateTime.now();
    return List.generate(7, (i) {
      final d = now.subtract(Duration(days: 6 - i));
      return logForDate(d);
    });
  }

  int ruqyahCountFor(String id) {
    _ensureRuqyahToday();
    return _ruqyahCounts[id] ?? 0;
  }

  void _ensureRuqyahToday() {
    final today = dateKeyFor(DateTime.now());
    if (_ruqyahDateKey != today) {
      _ruqyahDateKey = today;
      _ruqyahCounts.clear();
    }
  }

  void _load() {
    final box = _storage.settingsBox;
    final rawPlan = box.get(_keyKhatmah) as String?;
    if (rawPlan != null && rawPlan.isNotEmpty) {
      try {
        _khatmahPlan =
            KhatmahPlan.fromJson(jsonDecode(rawPlan) as Map<String, dynamic>);
      } catch (_) {}
    }

    final rawLogs = box.get(_keyWorshipLogs) as String?;
    if (rawLogs != null && rawLogs.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawLogs) as Map<String, dynamic>;
        decoded.forEach((k, v) {
          if (v is Map<String, dynamic>) {
            _logs[k] = DailyWorshipLog.fromJson(v);
          }
        });
      } catch (_) {}
    }

    final rawRuqyah = box.get(_keyRuqyahCounts) as String?;
    if (rawRuqyah != null && rawRuqyah.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawRuqyah) as Map<String, dynamic>;
        _ruqyahDateKey = (decoded['date'] as String?) ?? '';
        if (_ruqyahDateKey == dateKeyFor(DateTime.now())) {
          final counts = decoded['counts'];
          if (counts is Map<String, dynamic>) {
            counts.forEach((k, v) {
              _ruqyahCounts[k] = (v as num).toInt();
            });
          }
        }
      } catch (_) {}
    }

    final rawFavs = box.get(_keyFavHadiths) as String?;
    if (rawFavs != null && rawFavs.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawFavs);
        if (decoded is List) {
          _favoriteHadithIds.addAll(decoded.whereType<String>());
        }
      } catch (_) {}
    }

    _ramadanPreviewEnabled =
        (box.get(_keyRamadanPreview) as bool?) ?? false;
  }

  Future<void> _saveKhatmah() async {
    await _storage.settingsBox.put(
      _keyKhatmah,
      jsonEncode(_khatmahPlan.toJson()),
    );
  }

  Future<void> _saveLogs() async {
    // Retain last 35 days only to keep local storage lean.
    final cutoff = DateTime.now().subtract(const Duration(days: 35));
    final cutoffKey = dateKeyFor(cutoff);
    _logs.removeWhere((k, _) => k.compareTo(cutoffKey) < 0);
    await _storage.settingsBox.put(
      _keyWorshipLogs,
      jsonEncode(_logs.map((k, v) => MapEntry(k, v.toJson()))),
    );
  }

  Future<void> _saveRuqyah() async {
    await _storage.settingsBox.put(
      _keyRuqyahCounts,
      jsonEncode({'date': _ruqyahDateKey, 'counts': _ruqyahCounts}),
    );
  }

  Future<void> _saveFavoriteHadiths() async {
    await _storage.settingsBox.put(
      _keyFavHadiths,
      jsonEncode(_favoriteHadithIds.toList()),
    );
  }

  Future<void> toggleHadithFavorite(String id) async {
    if (!_favoriteHadithIds.remove(id)) {
      _favoriteHadithIds.add(id);
    }
    await _saveFavoriteHadiths();
    notifyListeners();
  }

  Future<void> startNewKhatmah({
    required int targetDays,
    bool splitByPrayer = false,
    int startPage = 1,
  }) async {
    _khatmahPlan = KhatmahPlan(
      targetDays: targetDays.clamp(1, 365),
      currentPage: startPage.clamp(1, KhatmahPlan.totalMushafPages),
      startDate: DateTime.now(),
      splitByPrayer: splitByPrayer,
      streakDays: 0,
      lastReadDateKey: '',
      todayPagesRead: 0,
      isActive: true,
    );
    await _saveKhatmah();
    notifyListeners();
  }

  Future<void> setKhatmahSplitByPrayer(bool value) async {
    _khatmahPlan = _khatmahPlan.copyWith(splitByPrayer: value);
    await _saveKhatmah();
    notifyListeners();
  }

  Future<void> setKhatmahTargetDays(int days) async {
    _khatmahPlan = _khatmahPlan.copyWith(targetDays: days.clamp(1, 365));
    await _saveKhatmah();
    notifyListeners();
  }

  Future<void> advanceKhatmahPages(int delta) async {
    final now = DateTime.now();
    final todayKey = dateKeyFor(now);
    final yesterdayKey = dateKeyFor(now.subtract(const Duration(days: 1)));

    final nextPage = (_khatmahPlan.currentPage + delta)
        .clamp(1, KhatmahPlan.totalMushafPages + 1);
    final actualAdded = mathMax0(nextPage - _khatmahPlan.currentPage);

    var streak = _khatmahPlan.streakDays;
    var todayPages = _khatmahPlan.todayPagesRead;
    if (_khatmahPlan.lastReadDateKey != todayKey) {
      todayPages = 0;
      if (actualAdded > 0) {
        streak = _khatmahPlan.lastReadDateKey == yesterdayKey ? streak + 1 : 1;
      }
    }
    todayPages = mathMax0(todayPages + delta);

    _khatmahPlan = _khatmahPlan.copyWith(
      currentPage: nextPage,
      streakDays: streak,
      lastReadDateKey: actualAdded > 0 ? todayKey : _khatmahPlan.lastReadDateKey,
      todayPagesRead: todayPages,
    );
    await _saveKhatmah();
    notifyListeners();
  }

  int mathMax0(int v) => v < 0 ? 0 : v;

  Future<void> setKhatmahPage(int page) async {
    _khatmahPlan = _khatmahPlan.copyWith(
      currentPage: page.clamp(1, KhatmahPlan.totalMushafPages + 1),
    );
    await _saveKhatmah();
    notifyListeners();
  }

  Future<void> toggleWorship(String key, {DateTime? date}) async {
    final target = date ?? DateTime.now();
    final dKey = dateKeyFor(target);
    final current = _logs[dKey] ?? DailyWorshipLog(dateKey: dKey);
    _logs[dKey] = current.toggled(key);
    await _saveLogs();
    notifyListeners();
  }

  Future<bool> incrementRuqyah(String id, int target) async {
    _ensureRuqyahToday();
    final current = _ruqyahCounts[id] ?? 0;
    if (current >= target) return true;
    final next = current + 1;
    _ruqyahCounts[id] = next;
    await _saveRuqyah();
    notifyListeners();
    return next >= target;
  }

  Future<void> resetRuqyah() async {
    _ensureRuqyahToday();
    _ruqyahCounts.clear();
    await _saveRuqyah();
    notifyListeners();
  }

  Future<void> setRamadanPreviewEnabled(bool value) async {
    _ramadanPreviewEnabled = value;
    await _storage.settingsBox.put(_keyRamadanPreview, value);
    notifyListeners();
  }
}
