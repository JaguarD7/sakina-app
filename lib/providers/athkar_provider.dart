import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/utils/arabic_utils.dart';
import '../data/models/athkar_models.dart';
import '../data/repositories/athkar_repository.dart';
import '../services/storage_service.dart';
import '../services/widget_sync_service.dart';
import 'settings_provider.dart';

class AthkarProvider extends ChangeNotifier {
  final StorageService _storage;
  final WidgetSyncService _widgetSyncService;
  final SettingsProvider _settings;

  final Map<String, int> _dailyCounts = {};
  String _currentDayKey = '';

  int _tasbihCount = 0;
  int _tasbihTarget = 33;
  int _tasbihTotalToday = 0;
  String _tasbihPresetId = TasbihPreset.presets.first.id;

  AthkarProvider({
    required this._storage,
    required this._widgetSyncService,
    required this._settings,
  }) {
    _load();
    unawaited(syncWidgetNow());
  }

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  void _load() {
    final box = _storage.athkarBox;
    _currentDayKey = _todayKey();
    final savedDay = box.get('dayKey') as String?;

    if (savedDay == _currentDayKey) {
      for (final item in AthkarRepository.allItems) {
        final v = box.get('item_${item.id}');
        if (v is int) _dailyCounts[item.id] = v;
      }
      _tasbihTotalToday = box.get('tasbihTotalToday', defaultValue: 0) as int;
    } else {
      _dailyCounts.clear();
      _tasbihTotalToday = 0;
      box.put('dayKey', _currentDayKey);
      box.put('tasbihTotalToday', 0);
    }

    _tasbihCount = box.get('tasbihCount', defaultValue: 0) as int;
    _tasbihTarget = box.get('tasbihTarget', defaultValue: 33) as int;
    _tasbihPresetId = box.get(
      'tasbihPresetId',
      defaultValue: TasbihPreset.presets.first.id,
    ) as String;
  }

  int get tasbihCount => _tasbihCount;
  int get tasbihTarget => _tasbihTarget;
  int get tasbihTotalToday => _tasbihTotalToday;
  TasbihPreset get activePreset => TasbihPreset.presets.firstWhere(
        (p) => p.id == _tasbihPresetId,
        orElse: () => TasbihPreset.presets.first,
      );

  int countFor(String itemId) => _dailyCounts[itemId] ?? 0;

  bool isItemComplete(DhikrItem item) => countFor(item.id) >= item.targetCount;

  /// Completion fraction (0.0 to 1.0) across all items in a category.
  double categoryProgress(String categoryId) {
    final items = AthkarRepository.itemsForCategory(categoryId);
    if (items.isEmpty) return 0;
    int completedItems = 0;
    for (final item in items) {
      if (isItemComplete(item)) completedItems++;
    }
    return completedItems / items.length;
  }

  int categoryPercent(String categoryId) =>
      (categoryProgress(categoryId) * 100).round().clamp(0, 100);

  String get activeWirdCategoryId {
    final hour = DateTime.now().hour;
    return (hour >= 4 && hour < 15) ? 'morning' : 'evening';
  }

  String activeWirdTitle({required bool isArabic}) {
    final isMorning = activeWirdCategoryId == 'morning';
    if (isArabic) return isMorning ? 'ورد الصباح' : 'ورد المساء';
    return isMorning ? 'Morning Wird' : 'Evening Wird';
  }

  double get activeWirdProgress => categoryProgress(activeWirdCategoryId);
  int get activeWirdPercent => categoryPercent(activeWirdCategoryId);

  Future<bool> incrementItem(DhikrItem item) async {
    _ensureToday();
    final current = _dailyCounts[item.id] ?? 0;
    if (current >= item.targetCount) return false;
    final next = current + 1;
    _dailyCounts[item.id] = next;
    await _storage.athkarBox.put('item_${item.id}', next);
    notifyListeners();
    unawaited(syncWidgetNow());
    return next >= item.targetCount;
  }

  Future<void> resetCategory(String categoryId) async {
    final items = AthkarRepository.itemsForCategory(categoryId);
    for (final item in items) {
      _dailyCounts.remove(item.id);
      await _storage.athkarBox.delete('item_${item.id}');
    }
    notifyListeners();
    unawaited(syncWidgetNow());
  }

  Future<bool> incrementTasbih() async {
    _ensureToday();
    _tasbihCount += 1;
    _tasbihTotalToday += 1;
    final hitTarget = _tasbihTarget > 0 && _tasbihCount % _tasbihTarget == 0;
    await Future.wait([
      _storage.athkarBox.put('tasbihCount', _tasbihCount),
      _storage.athkarBox.put('tasbihTotalToday', _tasbihTotalToday),
    ]);
    notifyListeners();
    unawaited(syncWidgetNow());
    return hitTarget;
  }

  Future<void> resetTasbih() async {
    _tasbihCount = 0;
    await _storage.athkarBox.put('tasbihCount', 0);
    notifyListeners();
    unawaited(syncWidgetNow());
  }

  Future<void> setTasbihTarget(int target) async {
    _tasbihTarget = target;
    await _storage.athkarBox.put('tasbihTarget', target);
    notifyListeners();
    unawaited(syncWidgetNow());
  }

  Future<void> setTasbihPreset(TasbihPreset preset) async {
    _tasbihPresetId = preset.id;
    _tasbihTarget = preset.defaultTarget;
    _tasbihCount = 0;
    await Future.wait([
      _storage.athkarBox.put('tasbihPresetId', preset.id),
      _storage.athkarBox.put('tasbihTarget', _tasbihTarget),
      _storage.athkarBox.put('tasbihCount', 0),
    ]);
    notifyListeners();
    unawaited(syncWidgetNow());
  }

  /// Reconciles any Tasbih taps performed directly on Android Home Screen Widget 3.
  Future<void> reconcileFromWidget() async {
    final widgetCount = await _widgetSyncService.readWidgetTasbihCount();
    if (widgetCount != null && widgetCount > _tasbihCount) {
      final delta = widgetCount - _tasbihCount;
      _tasbihCount = widgetCount;
      _tasbihTotalToday += delta;
      await Future.wait([
        _storage.athkarBox.put('tasbihCount', _tasbihCount),
        _storage.athkarBox.put('tasbihTotalToday', _tasbihTotalToday),
      ]);
      notifyListeners();
    }
  }

  void _ensureToday() {
    final today = _todayKey();
    if (today != _currentDayKey) {
      _currentDayKey = today;
      _dailyCounts.clear();
      _tasbihTotalToday = 0;
      _storage.athkarBox.put('dayKey', today);
      _storage.athkarBox.put('tasbihTotalToday', 0);
    }
  }

  Future<void> syncWidgetNow() async {
    final isAr = _settings.isArabic;
    final pct = activeWirdPercent;
    final title = activeWirdTitle(isArabic: isAr);
    final summary = isAr
        ? '$title: ${ArabicUtils.formatInt(pct)}٪'
        : '$title: $pct%';

    await _widgetSyncService.syncAthkarProgress(
      title: isAr ? 'الأذكار والتسبيح' : 'Athkar & Tasbih',
      percent: pct,
      summary: summary,
      tasbihCount: _tasbihCount,
      tasbihTarget: _tasbihTarget,
      tasbihPhrase: activePreset.phraseAr,
    );
  }
}
