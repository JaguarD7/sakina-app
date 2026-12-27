import 'package:hive_ce_flutter/hive_flutter.dart';

/// Offline-first persistent storage built on Hive CE.
class StorageService {
  static const String settingsBoxName = 'settings';
  static const String bookmarksBoxName = 'bookmarks';
  static const String athkarBoxName = 'athkar_progress';
  static const String prayerCacheBoxName = 'prayer_cache';

  late final Box<dynamic> settingsBox;
  late final Box<String> bookmarksBox;
  late final Box<dynamic> athkarBox;
  late final Box<String> prayerCacheBox;

  Future<void> init() async {
    await Hive.initFlutter();
    settingsBox = await Hive.openBox<dynamic>(settingsBoxName);
    bookmarksBox = await Hive.openBox<String>(bookmarksBoxName);
    athkarBox = await Hive.openBox<dynamic>(athkarBoxName);
    prayerCacheBox = await Hive.openBox<String>(prayerCacheBoxName);
  }
}
