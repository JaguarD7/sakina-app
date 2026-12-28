import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../data/models/prayer_models.dart';
import '../data/repositories/hadith_repository.dart';

/// Manages local prayer alerts, per-Muezzin custom Adhan sound channels
/// across Android (`res/raw/adhan_<id>.mp3`) and iOS (`adhan_<id>.caf`),
/// recurring hourly Athkar reminders, and recurring Prophetic Hadith reminders.
class NotificationService {
  static const String channelTakbeer = 'sakina_takbeer_v3';
  static const String channelAlert = 'sakina_alert';
  static const String channelAthkarHourly = 'sakina_athkar_hourly_v1';
  static const String channelHadithHourly = 'sakina_hadith_hourly_v1';
  static const String channelSpiritualReminders = 'sakina_spiritual_reminders_v1';

  static const int _prayerIdBase = 100;
  static const int _prayerIdEnd = 110;
  static const int _athkarIdBase = 200;
  static const int _athkarIdEnd = 224;
  static const int _hadithIdBase = 250;
  static const int _hadithIdEnd = 274;
  static const int _spiritualIdBase = 300;
  static const int _spiritualIdEnd = 310;
  static const int _testHadithId = 997;
  static const int _testAthkarId = 998;
  static const int _testAdhanId = 999;

  static String adhanChannelId(MuezzinVoice muezzin) =>
      'sakina_adhan_v3_${muezzin.id}';

  /// 24 authentic short Athkar (from Hisn al-Muslim / Sahih al-Bukhari & Muslim)
  /// rotated across the daily hourly reminder schedule.
  static const List<({String ar, String en})> hourlyAthkarMessages = [
    (ar: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ', en: 'SubhanAllahi wa bihamdihi, SubhanAllahil-Azim'),
    (ar: 'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ', en: 'La ilaha illAllah wahdahu la sharika lah, lahul-mulku wa lahul-hamd'),
    (ar: 'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ', en: 'Allahumma salli wa sallim ala Nabiyyina Muhammad'),
    (ar: 'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ', en: 'Astaghfirullahal-Azim wa atubu ilayh'),
    (ar: 'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ', en: 'Alhamdulillahi Rabbil-Alamin'),
    (ar: 'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ', en: 'La hawla wa la quwwata illa billah'),
    (ar: 'سُبْحَانَ اللَّهِ وَالْحَمْدُ لِلَّهِ وَلَا إِلَهَ إِلَّا اللَّهُ وَاللَّهُ أَكْبَرُ', en: 'SubhanAllah, walhamdulillah, wa la ilaha illAllah, wallahu Akbar'),
    (ar: 'حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ', en: 'HasbunAllahu wa ni\'mal-Wakeel'),
    (ar: 'لَا إِلَهَ إِلَّا أَنْتَ سُبْحَانَكَ إِنِّي كُنْتُ مِنَ الظَّالِمِينَ', en: 'La ilaha illa Anta Subhanaka inni kuntu minaz-zalimin'),
    (ar: 'يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ', en: 'Ya Hayyu Ya Qayyum, bi-rahmatika astagheeth'),
    (ar: 'اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ وَشُكْرِكَ وَحُسْنِ عِبَادَتِكَ', en: 'Allahumma a\'inni ala dhikrika wa shukrika wa husni ibadatik'),
    (ar: 'رَبِّ اغْفِرْ لِي وَلِوَالِدَيَّ وَلِلْمُؤْمِنِينَ', en: 'Rabbighfir li wa li-walidayya wa lil-mu\'minin'),
    (ar: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ عَدَدَ خَلْقِهِ وَرِضَا نَفْسِهِ وَزِنَةَ عَرْشِهِ وَمِدَادَ كَلِمَاتِهِ', en: 'SubhanAllahi wa bihamdihi adada khalqih wa rida nafsih'),
    (ar: 'اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِي الدُّنْيَا وَالْآخِرَةِ', en: 'Allahumma inni as\'alukal-afwa wal-afiyah fid-dunya wal-akhirah'),
    (ar: 'اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي', en: 'Allahumma innaka Afuwwun tuhibbul-afwa fa\'fu anni'),
    (ar: 'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ', en: 'Rabbana atina fid-dunya hasanah wa fil-akhirati hasanah'),
    (ar: 'يَا مُقَلِّبَ الْقُلُوبِ ثَبِّتْ قَلْبِي عَلَى دِينِكَ', en: 'Ya Muqallibal-qulub thabbit qalbi ala dinik'),
    (ar: 'أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ', en: 'Astaghfirullaha wa atubu ilayh'),
    (ar: 'اللَّهُمَّ إِنِّي أَسْأَلُكَ عِلْمًا نَافِعًا وَرِزْقًا طَيِّبًا وَعَمَلًا مُتَقَبَّلًا', en: 'Allahumma inni as\'aluka ilman nafi\'an wa rizqan tayyiban'),
    (ar: 'سُبْحَانَ اللَّهِ الْعَظِيمِ وَبِحَمْدِهِ', en: 'SubhanAllahil-Azim wa bihamdihi'),
    (ar: 'اللَّهُمَّ بَارِكْ لَنَا فِي أَوْقَاتِنَا وَأَعْمَالِنَا', en: 'Allahumma barik lana fi awqatina wa a\'malina'),
    (ar: 'اللَّهُ أَكْبَرُ كَبِيرًا، وَالْحَمْدُ لِلَّهِ كَثِيرًا، وَسُبْحَانَ اللَّهِ بُكْرَةً وَأَصِيلًا', en: 'Allahu Akbaru kabira, walhamdulillahi kathira'),
    (ar: 'تَوَكَّلْتُ عَلَى اللَّهِ، وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ', en: 'Tawakkaltu alallah, wa la hawla wa la quwwata illa billah'),
    (ar: 'رَضِيتُ بِاللَّهِ رَبًّا وَبِالْإِسْلَامِ دِينًا وَبِمُحَمَّدٍ ﷺ نَبِيًّا', en: 'Raditu billahi Rabban wa bil-Islami dinan wa bi-Muhammadin nabiyya'),
  ];

  /// Resolves an IANA timezone location name matching the device UTC [offset]
  /// so `tz.local` never silently defaults to UTC.
  static String resolveLocalLocationName(Duration offset, [DateTime? now]) {
    final hours = offset.inMinutes;
    const preferredByOffsetMinutes = <int, String>{
      180: 'Asia/Riyadh', // UTC+3 (KSA, Kuwait, Qatar, Bahrain, Iraq, Jordan)
      240: 'Asia/Dubai', // UTC+4 (UAE, Oman)
      120: 'Africa/Cairo', // UTC+2 (Egypt, Levant)
      60: 'Africa/Algiers', // UTC+1
      0: 'UTC',
      300: 'Asia/Karachi', // UTC+5
      330: 'Asia/Kolkata', // UTC+5:30
      420: 'Asia/Jakarta', // UTC+7
      480: 'Asia/Kuala_Lumpur', // UTC+8
      -300: 'America/New_York', // UTC-5
      -240: 'America/New_York', // UTC-4 EDT
      -480: 'America/Los_Angeles', // UTC-8
    };
    final preferred = preferredByOffsetMinutes[hours];
    if (preferred != null &&
        tz.timeZoneDatabase.locations.containsKey(preferred)) {
      return preferred;
    }

    final refMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
    for (final entry in tz.timeZoneDatabase.locations.entries) {
      if (entry.value.timeZone(refMs).offset == offset) {
        return entry.key;
      }
    }
    return 'UTC';
  }

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final Set<String> _createdChannels = <String>{};
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized || kIsWeb) return;
    try {
      tz_data.initializeTimeZones();
      final now = DateTime.now();
      final localZone = resolveLocalLocationName(now.timeZoneOffset, now);
      try {
        tz.setLocalLocation(tz.getLocation(localZone));
      } catch (_) {
        tz.setLocalLocation(tz.UTC);
      }

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
        defaultPresentAlert: true,
        defaultPresentBadge: true,
        defaultPresentSound: true,
        defaultPresentBanner: true,
        defaultPresentList: true,
      );
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: androidInit,
          iOS: darwinInit,
        ),
      );

      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        // Delete legacy v1/v2 channels that may have been cached without raw MP3 sound files.
        for (final legacy in <String>[
          'sakina_takbeer_v2',
          'sakina_takbeer',
          for (final m in MuezzinVoice.available) 'sakina_adhan_${m.id}',
        ]) {
          try {
            await android.deleteNotificationChannel(channelId: legacy);
          } catch (_) {}
        }

        await android.createNotificationChannel(
          const AndroidNotificationChannel(
            channelTakbeer,
            'تكبير الصلاة',
            description: 'تنبيهات دخول وقت الصلاة بالتكبير',
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
            sound: RawResourceAndroidNotificationSound(
              MuezzinVoice.takbeerRawResource,
            ),
            audioAttributesUsage: AudioAttributesUsage.alarm,
          ),
        );
        _createdChannels.add(channelTakbeer);

        await android.createNotificationChannel(
          const AndroidNotificationChannel(
            channelAlert,
            'إشعارات الصلاة',
            description: 'تذكير هادئ بمواعيد الصلوات',
            importance: Importance.high,
            playSound: true,
            enableVibration: true,
          ),
        );
        _createdChannels.add(channelAlert);

        await android.createNotificationChannel(
          const AndroidNotificationChannel(
            channelAthkarHourly,
            'تذكير الأذكار كل ساعة',
            description: 'إشعارات ذكر الله وتذكير الأذكار الدورية تلقائياً',
            importance: Importance.high,
            playSound: true,
            enableVibration: true,
          ),
        );
        _createdChannels.add(channelAthkarHourly);

        await android.createNotificationChannel(
          const AndroidNotificationChannel(
            channelHadithHourly,
            'تذكير الأحاديث النبوية',
            description: 'إشعارات دورية بأحاديث نبوية صحيحة وموثّقة',
            importance: Importance.high,
            playSound: true,
            enableVibration: true,
          ),
        );
        _createdChannels.add(channelHadithHourly);

        await android.createNotificationChannel(
          const AndroidNotificationChannel(
            channelSpiritualReminders,
            'تذكيرات السنن والمناسبات',
            description: 'سورة الكهف والملك والثلث الأخير وصيام الإثنين والخميس',
            importance: Importance.high,
            playSound: true,
            enableVibration: true,
          ),
        );
        _createdChannels.add(channelSpiritualReminders);

        await _ensureAdhanChannel(
          MuezzinVoice.byId(MuezzinVoice.defaultMainId),
        );
      }
      _initialized = true;
    } catch (_) {
      // Safe no-op in unit/widget tests or unsupported hosts.
    }
  }

  Future<void> _ensureAdhanChannel(MuezzinVoice muezzin) async {
    final channelId = adhanChannelId(muezzin);
    if (_createdChannels.contains(channelId)) return;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;
    await android.createNotificationChannel(
      AndroidNotificationChannel(
        channelId,
        'أذان • ${muezzin.nameAr}',
        description: 'إشعارات دخول وقت الصلاة بصوت ${muezzin.nameAr}',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        sound: RawResourceAndroidNotificationSound(muezzin.androidRawResource),
        audioAttributesUsage: AudioAttributesUsage.alarm,
      ),
    );
    _createdChannels.add(channelId);
  }

  Future<bool> requestPermissions() async {
    if (kIsWeb) return false;
    var granted = true;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        final notifOk = await android.requestNotificationsPermission();
        if (notifOk != null) granted = notifOk;
        await android.requestExactAlarmsPermission();
      }

      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        final iosOk = await ios.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        granted = iosOk ?? false;
      }
    } catch (_) {
      return false;
    }
    return granted;
  }

  Future<int> getPendingCount() async {
    if (kIsWeb) return 0;
    try {
      if (!_initialized) await init();
      final pending = await _plugin.pendingNotificationRequests();
      return pending.length;
    } catch (_) {
      return 0;
    }
  }

  NotificationDetails _detailsForMode({
    required PrayerAlertMode mode,
    required MuezzinVoice muezzin,
    required String body,
  }) {
    switch (mode) {
      case PrayerAlertMode.adhan:
        return NotificationDetails(
          android: AndroidNotificationDetails(
            adhanChannelId(muezzin),
            'أذان • ${muezzin.nameAr}',
            channelDescription: body,
            importance: Importance.max,
            priority: Priority.max,
            playSound: true,
            enableVibration: true,
            sound: RawResourceAndroidNotificationSound(
              muezzin.androidRawResource,
            ),
            audioAttributesUsage: AudioAttributesUsage.alarm,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
            presentBanner: true,
            presentList: true,
            interruptionLevel: InterruptionLevel.timeSensitive,
            sound: muezzin.iosSoundFile,
          ),
        );
      case PrayerAlertMode.takbeer:
        return NotificationDetails(
          android: AndroidNotificationDetails(
            channelTakbeer,
            'تكبير الصلاة',
            channelDescription: body,
            importance: Importance.max,
            priority: Priority.max,
            playSound: true,
            enableVibration: true,
            sound: const RawResourceAndroidNotificationSound(
              MuezzinVoice.takbeerRawResource,
            ),
            audioAttributesUsage: AudioAttributesUsage.alarm,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
            presentBanner: true,
            presentList: true,
            interruptionLevel: InterruptionLevel.timeSensitive,
            sound: MuezzinVoice.takbeerIosSoundFile,
          ),
        );
      case PrayerAlertMode.notification:
      case PrayerAlertMode.silent:
        return NotificationDetails(
          android: AndroidNotificationDetails(
            channelAlert,
            'إشعارات الصلاة',
            channelDescription: body,
            importance: Importance.high,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
            presentBanner: true,
            presentList: true,
          ),
        );
    }
  }

  NotificationDetails _athkarDetails({required String body}) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelAthkarHourly,
        'تذكير الأذكار كل ساعة',
        channelDescription: body,
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        styleInformation: BigTextStyleInformation(body),
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        presentBanner: true,
        presentList: true,
      ),
    );
  }

  NotificationDetails _hadithDetails({required String body}) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelHadithHourly,
        'تذكير الأحاديث النبوية',
        channelDescription: body,
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        styleInformation: BigTextStyleInformation(body),
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        presentBanner: true,
        presentList: true,
      ),
    );
  }

  Future<void> _zonedScheduleSafe({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails details,
  }) async {
    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (_) {
      // Graceful fallback if exact alarm permission is withheld by OEM/user
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }

  Future<void> schedulePrayerAlerts({
    required DayPrayerSchedule schedule,
    required Map<PrayerName, PrayerAlertMode> modes,
    required MuezzinVoice Function(PrayerName) muezzinForPrayer,
    required bool isArabic,
  }) async {
    if (!_initialized) {
      await init();
    }
    if (!_initialized || kIsWeb) return;
    try {
      // Cancel ONLY prayer notification IDs (100..109).
      for (var id = _prayerIdBase; id < _prayerIdEnd; id++) {
        await _plugin.cancel(id: id);
      }
      final now = DateTime.now();

      for (final entry in schedule.entries) {
        if (!entry.name.isObligatory) continue;
        final mode = modes[entry.name] ?? PrayerAlertMode.notification;
        if (mode == PrayerAlertMode.silent) continue;

        var scheduled = entry.time;
        if (!scheduled.isAfter(now)) {
          scheduled = scheduled.add(const Duration(days: 1));
        }
        final tzTime = tz.TZDateTime.from(scheduled, tz.local);

        final muezzin = muezzinForPrayer(entry.name);
        if (mode == PrayerAlertMode.adhan) {
          await _ensureAdhanChannel(muezzin);
        }

        final title = isArabic
            ? 'حان الآن موعد صلاة ${entry.name.label(isArabic: true)}'
            : 'Time for ${entry.name.label(isArabic: false)} Prayer';
        final body = mode == PrayerAlertMode.adhan
            ? (isArabic
                ? 'بصوت ${muezzin.nameAr} • أقم صلاتك تنعم بالسكينة'
                : 'Adhan by ${muezzin.nameEn} • Establish your prayer in peace')
            : (isArabic
                ? 'أقم صلاتك تنعم بالسكينة والطمأنينة'
                : 'Establish your prayer and find peace in remembrance of Allah');

        final details = _detailsForMode(
          mode: mode,
          muezzin: muezzin,
          body: body,
        );

        await _zonedScheduleSafe(
          id: _prayerIdBase + entry.name.index,
          title: title,
          body: body,
          scheduledDate: tzTime,
          details: details,
        );
      }
    } catch (_) {}
  }

  /// Schedules recurring daily Athkar reminder notifications at `:00` of every
  /// [intervalHours] (`1`, `2`, `3`, or `4` hours).
  Future<void> scheduleHourlyAthkar({
    required bool enabled,
    required int intervalHours,
    required bool isArabic,
  }) async {
    if (!_initialized) {
      await init();
    }
    if (!_initialized || kIsWeb) return;
    try {
      // Cancel ONLY Athkar reminder IDs (200..223).
      for (var id = _athkarIdBase; id < _athkarIdEnd; id++) {
        await _plugin.cancel(id: id);
      }
      if (!enabled) return;

      final step = intervalHours.clamp(1, 4);
      final now = DateTime.now();
      final title = isArabic ? 'ذكر الله • سَكِينَة' : 'Remembrance • Sakina';

      for (var hour = 0; hour < 24; hour += step) {
        var scheduled = DateTime(now.year, now.month, now.day, hour, 0);
        if (!scheduled.isAfter(now)) {
          scheduled = scheduled.add(const Duration(days: 1));
        }
        final tzTime = tz.TZDateTime.from(scheduled, tz.local);
        final msg = hourlyAthkarMessages[hour % hourlyAthkarMessages.length];
        final body = isArabic ? msg.ar : msg.en;

        await _zonedScheduleSafe(
          id: _athkarIdBase + hour,
          title: title,
          body: body,
          scheduledDate: tzTime,
          details: _athkarDetails(body: body),
        );
      }
    } catch (_) {}
  }

  /// Schedules recurring daily Prophetic Hadith notifications at `:30` of every
  /// [intervalHours] (`1`, `2`, `3`, or `4` hours), offset 30 minutes from Athkar
  /// notifications so they never collide.
  Future<void> scheduleHourlyHadiths({
    required bool enabled,
    required int intervalHours,
    required bool isArabic,
  }) async {
    if (!_initialized) {
      await init();
    }
    if (!_initialized || kIsWeb) return;
    try {
      // Cancel ONLY Hadith reminder IDs (250..273).
      for (var id = _hadithIdBase; id < _hadithIdEnd; id++) {
        await _plugin.cancel(id: id);
      }
      if (!enabled) return;

      final step = intervalHours.clamp(1, 4);
      final now = DateTime.now();
      final hadiths = HadithRepository.all;
      final title = isArabic ? 'حديث نبوي • سَكِينَة' : 'Prophetic Hadith • Sakina';

      for (var hour = 0; hour < 24; hour += step) {
        var scheduled = DateTime(now.year, now.month, now.day, hour, 30);
        if (!scheduled.isAfter(now)) {
          scheduled = scheduled.add(const Duration(days: 1));
        }
        final tzTime = tz.TZDateTime.from(scheduled, tz.local);
        final h = hadiths[hour % hadiths.length];
        final body = isArabic
            ? '«${h.arabicText}» — ${h.sourceAr}'
            : '"${h.englishText}" — ${h.sourceEn}';

        await _zonedScheduleSafe(
          id: _hadithIdBase + hour,
          title: title,
          body: body,
          scheduledDate: tzTime,
          details: _hadithDetails(body: body),
        );
      }
    } catch (_) {}
  }

  NotificationDetails _spiritualDetails({required String body}) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelSpiritualReminders,
        'تذكيرات السنن والمناسبات',
        channelDescription: body,
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        styleInformation: BigTextStyleInformation(body),
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        presentBanner: true,
        presentList: true,
      ),
    );
  }

  tz.TZDateTime _nextWeekdayTime(int weekday, int hour, int minute) {
    final now = DateTime.now();
    var scheduled = DateTime(now.year, now.month, now.day, hour, minute);
    while (scheduled.weekday != weekday || !scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return tz.TZDateTime.from(scheduled, tz.local);
  }

  /// Schedules Sunnah & seasonal reminders using IDs `300..309`.
  Future<void> scheduleSpiritualReminders({
    required bool fridayKahf,
    required bool nightlyMulk,
    required bool lastThird,
    required bool monThuFasting,
    required DateTime lastThirdTime,
    required bool isArabic,
  }) async {
    if (!_initialized) {
      await init();
    }
    if (!_initialized || kIsWeb) return;
    try {
      for (var id = _spiritualIdBase; id < _spiritualIdEnd; id++) {
        await _plugin.cancel(id: id);
      }
      final now = DateTime.now();

      if (fridayKahf) {
        final body = isArabic
            ? 'لا تنسَ قراءة سورة الكهف والإكثار من الصلاة على النبي ﷺ'
            : 'Read Surah Al-Kahf and send blessings upon the Prophet ﷺ';
        try {
          await _plugin.zonedSchedule(
            id: 300,
            title: isArabic ? 'جمعة مباركة • سورة الكهف' : 'Blessed Friday • Al-Kahf',
            body: body,
            scheduledDate: _nextWeekdayTime(DateTime.friday, 9, 0),
            notificationDetails: _spiritualDetails(body: body),
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          );
        } catch (_) {}
      }

      if (nightlyMulk) {
        var scheduled = DateTime(now.year, now.month, now.day, 22, 0);
        if (!scheduled.isAfter(now)) {
          scheduled = scheduled.add(const Duration(days: 1));
        }
        final body = isArabic
            ? 'قراءة سورة الملك قبل النوم تُنجي صاحبها بإذن الله'
            : 'Reciting Surah Al-Mulk before sleep is a blessed nightly Sunnah';
        await _zonedScheduleSafe(
          id: 301,
          title: isArabic ? 'ورد قبل النوم • سورة الملك' : 'Nightly Sunnah • Al-Mulk',
          body: body,
          scheduledDate: tz.TZDateTime.from(scheduled, tz.local),
          details: _spiritualDetails(body: body),
        );
      }

      if (lastThird) {
        var scheduled = DateTime(
          now.year,
          now.month,
          now.day,
          lastThirdTime.hour,
          lastThirdTime.minute,
        );
        if (!scheduled.isAfter(now)) {
          scheduled = scheduled.add(const Duration(days: 1));
        }
        final body = isArabic
            ? 'بدأ الثلث الأخير من الليل — ساعة استجابة الدعاء وصلاة الوتر'
            : 'The last third of the night has begun — a blessed time for Dua and Witr';
        await _zonedScheduleSafe(
          id: 302,
          title: isArabic ? 'الثلث الأخير من الليل' : 'Last Third of the Night',
          body: body,
          scheduledDate: tz.TZDateTime.from(scheduled, tz.local),
          details: _spiritualDetails(body: body),
        );
      }

      if (monThuFasting) {
        final sunBody = isArabic
            ? 'تذكير: غداً الإثنين — سنّة صيام الإثنين والخميس'
            : 'Reminder: Tomorrow is Monday — blessed Sunnah fasting day';
        final wedBody = isArabic
            ? 'تذكير: غداً الخميس — سنّة صيام الإثنين والخميس'
            : 'Reminder: Tomorrow is Thursday — blessed Sunnah fasting day';
        try {
          await _plugin.zonedSchedule(
            id: 303,
            title: isArabic ? 'صيام الإثنين' : 'Monday Fasting',
            body: sunBody,
            scheduledDate: _nextWeekdayTime(DateTime.sunday, 20, 30),
            notificationDetails: _spiritualDetails(body: sunBody),
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          );
          await _plugin.zonedSchedule(
            id: 304,
            title: isArabic ? 'صيام الخميس' : 'Thursday Fasting',
            body: wedBody,
            scheduledDate: _nextWeekdayTime(DateTime.wednesday, 20, 30),
            notificationDetails: _spiritualDetails(body: wedBody),
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          );
        } catch (_) {}
      }
    } catch (_) {}
  }

  Future<bool> showTestAthkarNotification({required bool isArabic}) async {
    if (!_initialized) {
      await init();
    }
    if (!_initialized || kIsWeb) return false;
    try {
      final granted = await requestPermissions();
      if (!granted) return false;
      final msg = hourlyAthkarMessages[
          DateTime.now().hour % hourlyAthkarMessages.length];
      final body = isArabic ? msg.ar : msg.en;
      await _plugin.show(
        id: _testAthkarId,
        title: isArabic ? 'تذكير الأذكار — سَكِينَة' : 'Sakina Athkar Reminder',
        body: body,
        notificationDetails: _athkarDetails(body: body),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> showTestHadithNotification({required bool isArabic}) async {
    if (!_initialized) {
      await init();
    }
    if (!_initialized || kIsWeb) return false;
    try {
      final granted = await requestPermissions();
      if (!granted) return false;
      final h = HadithRepository.dailyHadith(DateTime.now());
      final body = isArabic
          ? '«${h.arabicText}» — ${h.sourceAr}'
          : '"${h.englishText}" — ${h.sourceEn}';
      await _plugin.show(
        id: _testHadithId,
        title: isArabic ? 'حديث نبوي — سَكِينَة' : 'Sakina Prophetic Hadith',
        body: body,
        notificationDetails: _hadithDetails(body: body),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> showTestAlert({
    required bool isArabic,
    required MuezzinVoice muezzin,
  }) async {
    if (!_initialized) {
      await init();
    }
    if (!_initialized || kIsWeb) return false;
    try {
      final granted = await requestPermissions();
      if (!granted) return false;
      await _ensureAdhanChannel(muezzin);
      final body = isArabic
          ? 'بصوت ${muezzin.nameAr} • الأذان والتنبيهات تعمل بنجاح'
          : 'Adhan by ${muezzin.nameEn} • Prayer alerts are working beautifully.';
      await _plugin.show(
        id: _testAdhanId,
        title: isArabic ? 'تجربة الأذان — سَكِينَة' : 'Sakina Adhan Test',
        body: body,
        notificationDetails: _detailsForMode(
          mode: PrayerAlertMode.adhan,
          muezzin: muezzin,
          body: body,
        ),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Schedules a one-shot test Adhan [seconds] from now so users can lock their
  /// iPhone / Android screen and verify real background Adhan audio delivery.
  Future<bool> scheduleTestAdhanInSeconds({
    int seconds = 5,
    required bool isArabic,
    required MuezzinVoice muezzin,
  }) async {
    if (!_initialized) {
      await init();
    }
    if (!_initialized || kIsWeb) return false;
    try {
      final granted = await requestPermissions();
      if (!granted) return false;
      await _ensureAdhanChannel(muezzin);
      final scheduled = tz.TZDateTime.now(tz.local).add(
        Duration(seconds: seconds.clamp(3, 60)),
      );
      final body = isArabic
          ? 'بصوت ${muezzin.nameAr} • يعمل الأذان حتى والشاشة مقفلة'
          : 'Adhan by ${muezzin.nameEn} • Lock-screen delivery confirmed';
      final details = _detailsForMode(
        mode: PrayerAlertMode.adhan,
        muezzin: muezzin,
        body: body,
      );
      try {
        await _plugin.zonedSchedule(
          id: _testAdhanId,
          title: isArabic ? 'تجربة الأذان — سَكِينَة' : 'Sakina Adhan Test',
          body: body,
          scheduledDate: scheduled,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        );
      } catch (_) {
        await _plugin.zonedSchedule(
          id: _testAdhanId,
          title: isArabic ? 'تجربة الأذان — سَكِينَة' : 'Sakina Adhan Test',
          body: body,
          scheduledDate: scheduled,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
      return true;
    } catch (_) {
      return false;
    }
  }
}
