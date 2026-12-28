import 'dart:math' as math;

import 'package:hijri/hijri_calendar.dart';

import 'prayer_models.dart';

/// Persistent Quran completion (Khatmah) planner state.
class KhatmahPlan {
  static const int totalMushafPages = 604;

  final int targetDays;
  final int currentPage;
  final DateTime startDate;
  final bool splitByPrayer;
  final int streakDays;
  final String lastReadDateKey;
  final int todayPagesRead;
  final bool isActive;

  const KhatmahPlan({
    this.targetDays = 30,
    this.currentPage = 1,
    required this.startDate,
    this.splitByPrayer = false,
    this.streakDays = 0,
    this.lastReadDateKey = '',
    this.todayPagesRead = 0,
    this.isActive = true,
  });

  int get pagesPerDay => (totalMushafPages / targetDays.clamp(1, 365)).ceil();

  int get pagesPerPrayer => (pagesPerDay / 5).ceil();

  int get remainingPages => (totalMushafPages - (currentPage - 1)).clamp(0, totalMushafPages);

  double get progress => ((currentPage - 1) / totalMushafPages).clamp(0.0, 1.0);

  int get progressPercent => (progress * 100).round();

  bool get isCompleted => currentPage > totalMushafPages;

  DateTime get expectedFinishDate {
    final daysLeft = (remainingPages / pagesPerDay.clamp(1, 604)).ceil();
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day).add(Duration(days: daysLeft));
  }

  KhatmahPlan copyWith({
    int? targetDays,
    int? currentPage,
    DateTime? startDate,
    bool? splitByPrayer,
    int? streakDays,
    String? lastReadDateKey,
    int? todayPagesRead,
    bool? isActive,
  }) {
    return KhatmahPlan(
      targetDays: targetDays ?? this.targetDays,
      currentPage: currentPage ?? this.currentPage,
      startDate: startDate ?? this.startDate,
      splitByPrayer: splitByPrayer ?? this.splitByPrayer,
      streakDays: streakDays ?? this.streakDays,
      lastReadDateKey: lastReadDateKey ?? this.lastReadDateKey,
      todayPagesRead: todayPagesRead ?? this.todayPagesRead,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toJson() => {
        'targetDays': targetDays,
        'currentPage': currentPage,
        'startDate': startDate.toIso8601String(),
        'splitByPrayer': splitByPrayer,
        'streakDays': streakDays,
        'lastReadDateKey': lastReadDateKey,
        'todayPagesRead': todayPagesRead,
        'isActive': isActive,
      };

  factory KhatmahPlan.fromJson(Map<String, dynamic> json) {
    return KhatmahPlan(
      targetDays: ((json['targetDays'] as num?)?.toInt() ?? 30).clamp(1, 365),
      currentPage:
          ((json['currentPage'] as num?)?.toInt() ?? 1).clamp(1, totalMushafPages + 1),
      startDate: DateTime.tryParse((json['startDate'] as String?) ?? '') ??
          DateTime.now(),
      splitByPrayer: (json['splitByPrayer'] as bool?) ?? false,
      streakDays: (json['streakDays'] as num?)?.toInt() ?? 0,
      lastReadDateKey: (json['lastReadDateKey'] as String?) ?? '',
      todayPagesRead: (json['todayPagesRead'] as num?)?.toInt() ?? 0,
      isActive: (json['isActive'] as bool?) ?? true,
    );
  }
}

/// Private on-device daily worship tracker log (5 Fard + 4 Sunnah/Nafilah).
class DailyWorshipLog {
  final String dateKey;
  final bool fajr;
  final bool dhuhr;
  final bool asr;
  final bool maghrib;
  final bool isha;
  final bool sunnahRawatib;
  final bool duha;
  final bool witr;
  final bool qiyam;

  const DailyWorshipLog({
    required this.dateKey,
    this.fajr = false,
    this.dhuhr = false,
    this.asr = false,
    this.maghrib = false,
    this.isha = false,
    this.sunnahRawatib = false,
    this.duha = false,
    this.witr = false,
    this.qiyam = false,
  });

  int get obligatoryCount =>
      (fajr ? 1 : 0) +
      (dhuhr ? 1 : 0) +
      (asr ? 1 : 0) +
      (maghrib ? 1 : 0) +
      (isha ? 1 : 0);

  int get sunnahCount =>
      (sunnahRawatib ? 1 : 0) +
      (duha ? 1 : 0) +
      (witr ? 1 : 0) +
      (qiyam ? 1 : 0);

  int get totalCount => obligatoryCount + sunnahCount;

  double get completionRatio => totalCount / 9.0;

  bool valueForKey(String key) {
    switch (key) {
      case 'fajr':
        return fajr;
      case 'dhuhr':
        return dhuhr;
      case 'asr':
        return asr;
      case 'maghrib':
        return maghrib;
      case 'isha':
        return isha;
      case 'sunnahRawatib':
        return sunnahRawatib;
      case 'duha':
        return duha;
      case 'witr':
        return witr;
      case 'qiyam':
        return qiyam;
      default:
        return false;
    }
  }

  DailyWorshipLog toggled(String key) {
    switch (key) {
      case 'fajr':
        return copyWith(fajr: !fajr);
      case 'dhuhr':
        return copyWith(dhuhr: !dhuhr);
      case 'asr':
        return copyWith(asr: !asr);
      case 'maghrib':
        return copyWith(maghrib: !maghrib);
      case 'isha':
        return copyWith(isha: !isha);
      case 'sunnahRawatib':
        return copyWith(sunnahRawatib: !sunnahRawatib);
      case 'duha':
        return copyWith(duha: !duha);
      case 'witr':
        return copyWith(witr: !witr);
      case 'qiyam':
        return copyWith(qiyam: !qiyam);
      default:
        return this;
    }
  }

  DailyWorshipLog copyWith({
    bool? fajr,
    bool? dhuhr,
    bool? asr,
    bool? maghrib,
    bool? isha,
    bool? sunnahRawatib,
    bool? duha,
    bool? witr,
    bool? qiyam,
  }) {
    return DailyWorshipLog(
      dateKey: dateKey,
      fajr: fajr ?? this.fajr,
      dhuhr: dhuhr ?? this.dhuhr,
      asr: asr ?? this.asr,
      maghrib: maghrib ?? this.maghrib,
      isha: isha ?? this.isha,
      sunnahRawatib: sunnahRawatib ?? this.sunnahRawatib,
      duha: duha ?? this.duha,
      witr: witr ?? this.witr,
      qiyam: qiyam ?? this.qiyam,
    );
  }

  Map<String, dynamic> toJson() => {
        'dateKey': dateKey,
        'fajr': fajr,
        'dhuhr': dhuhr,
        'asr': asr,
        'maghrib': maghrib,
        'isha': isha,
        'sunnahRawatib': sunnahRawatib,
        'duha': duha,
        'witr': witr,
        'qiyam': qiyam,
      };

  factory DailyWorshipLog.fromJson(Map<String, dynamic> json) {
    return DailyWorshipLog(
      dateKey: (json['dateKey'] as String?) ?? '',
      fajr: (json['fajr'] as bool?) ?? false,
      dhuhr: (json['dhuhr'] as bool?) ?? false,
      asr: (json['asr'] as bool?) ?? false,
      maghrib: (json['maghrib'] as bool?) ?? false,
      isha: (json['isha'] as bool?) ?? false,
      sunnahRawatib: (json['sunnahRawatib'] as bool?) ?? false,
      duha: (json['duha'] as bool?) ?? false,
      witr: (json['witr'] as bool?) ?? false,
      qiyam: (json['qiyam'] as bool?) ?? false,
    );
  }
}

/// Calculated daily Nafilah & Ramadan-aware spiritual timings.
class NafilahTimes {
  final DateTime duhaStart;
  final DateTime duhaEnd;
  final DateTime islamicMidnight;
  final DateTime lastThirdStart;
  final DateTime fridayLastHourStart;
  final DateTime imsak;
  final DateTime iftar;
  final DateTime nightEnd;

  const NafilahTimes({
    required this.duhaStart,
    required this.duhaEnd,
    required this.islamicMidnight,
    required this.lastThirdStart,
    required this.fridayLastHourStart,
    required this.imsak,
    required this.iftar,
    required this.nightEnd,
  });
}

class SpiritualTimeCalculator {
  SpiritualTimeCalculator._();

  static NafilahTimes compute(
    DayPrayerSchedule today, {
    DateTime? tomorrowFajr,
  }) {
    final fajr = today.timeFor(PrayerName.fajr);
    final sunrise = today.timeFor(PrayerName.sunrise);
    final dhuhr = today.timeFor(PrayerName.dhuhr);
    final maghrib = today.timeFor(PrayerName.maghrib);
    final nextFajr = tomorrowFajr ?? fajr.add(const Duration(days: 1));

    final nightSeconds = math.max(
      1,
      nextFajr.difference(maghrib).inSeconds,
    );

    return NafilahTimes(
      duhaStart: sunrise.add(const Duration(minutes: 15)),
      duhaEnd: dhuhr.subtract(const Duration(minutes: 10)),
      islamicMidnight: maghrib.add(Duration(seconds: (nightSeconds / 2).round())),
      lastThirdStart:
          maghrib.add(Duration(seconds: (nightSeconds * 2 / 3).round())),
      fridayLastHourStart: maghrib.subtract(const Duration(minutes: 60)),
      imsak: fajr.subtract(const Duration(minutes: 10)),
      iftar: maghrib,
      nightEnd: nextFajr,
    );
  }
}

class IslamicOccasion {
  final String id;
  final String titleAr;
  final String titleEn;
  final String descAr;
  final String descEn;
  final int daysRemaining;
  final DateTime gregorianDate;
  final bool isToday;

  const IslamicOccasion({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.descAr,
    required this.descEn,
    required this.daysRemaining,
    required this.gregorianDate,
    required this.isToday,
  });
}

class IslamicOccasionCalculator {
  IslamicOccasionCalculator._();

  static bool isRamadan(DateTime now, {int hijriOffset = 0}) {
    final adjusted = now.add(Duration(days: hijriOffset.clamp(-2, 2)));
    final h = HijriCalendar.fromDate(adjusted);
    return h.hMonth == 9;
  }

  static bool isWhiteDay(DateTime now, {int hijriOffset = 0}) {
    final adjusted = now.add(Duration(days: hijriOffset.clamp(-2, 2)));
    final h = HijriCalendar.fromDate(adjusted);
    return h.hDay >= 13 && h.hDay <= 15 && h.hMonth != 9;
  }

  static DateTime _findNextHijriDate(
    DateTime start,
    int targetMonth,
    int targetDay,
    int hijriOffset,
  ) {
    final base = DateTime(start.year, start.month, start.day);
    for (var i = 0; i <= 380; i++) {
      final candidate = base.add(Duration(days: i));
      final adjusted = candidate.add(Duration(days: hijriOffset.clamp(-2, 2)));
      final h = HijriCalendar.fromDate(adjusted);
      if (h.hMonth == targetMonth && h.hDay == targetDay) {
        return candidate;
      }
    }
    return base;
  }

  static DateTime _findNextWhiteDay(DateTime start, int hijriOffset) {
    final base = DateTime(start.year, start.month, start.day);
    for (var i = 0; i <= 40; i++) {
      final candidate = base.add(Duration(days: i));
      final adjusted = candidate.add(Duration(days: hijriOffset.clamp(-2, 2)));
      final h = HijriCalendar.fromDate(adjusted);
      if (h.hDay == 13 && h.hMonth != 9) {
        return candidate;
      }
    }
    return base;
  }

  static List<IslamicOccasion> upcoming(
    DateTime now, {
    int hijriOffset = 0,
  }) {
    final base = DateTime(now.year, now.month, now.day);
    final specs = <({
      String id,
      int month,
      int day,
      String titleAr,
      String titleEn,
      String descAr,
      String descEn,
    })>[
      (
        id: 'ramadan',
        month: 9,
        day: 1,
        titleAr: 'شهر رمضان المبارك',
        titleEn: 'Ramadan',
        descAr: 'بداية شهر الصيام والقيام والقرآن',
        descEn: 'The blessed month of fasting and Quran',
      ),
      (
        id: 'last_ten',
        month: 9,
        day: 21,
        titleAr: 'العشر الأواخر من رمضان',
        titleEn: 'Last 10 Nights of Ramadan',
        descAr: 'تحرّوا ليلة القدر في الوتر من العشر الأواخر',
        descEn: 'Seek Laylat al-Qadr in the odd nights',
      ),
      (
        id: 'eid_fitr',
        month: 10,
        day: 1,
        titleAr: 'عيد الفطر المبارك',
        titleEn: 'Eid al-Fitr',
        descAr: 'أول أيام شوال وفرحة إتمام الصيام',
        descEn: 'Celebration marking the end of Ramadan',
      ),
      (
        id: 'arafah',
        month: 12,
        day: 9,
        titleAr: 'يوم عرفة',
        titleEn: 'Day of Arafah',
        descAr: 'صيامه يكفّر السنة الماضية والباقية',
        descEn: 'Fasting expiates sins of two years',
      ),
      (
        id: 'eid_adha',
        month: 12,
        day: 10,
        titleAr: 'عيد الأضحى المبارك',
        titleEn: 'Eid al-Adha',
        descAr: 'أعظم أيام العام عند الله',
        descEn: 'The Festival of Sacrifice',
      ),
      (
        id: 'ashura',
        month: 1,
        day: 10,
        titleAr: 'يوم عاشوراء',
        titleEn: 'Day of Ashura',
        descAr: 'صيامه يكفّر السنة الماضية',
        descEn: 'Fasting expiates the previous year',
      ),
    ];

    final list = <IslamicOccasion>[];
    for (final s in specs) {
      final target = _findNextHijriDate(base, s.month, s.day, hijriOffset);
      final diff = target.difference(base).inDays;
      list.add(
        IslamicOccasion(
          id: s.id,
          titleAr: s.titleAr,
          titleEn: s.titleEn,
          descAr: s.descAr,
          descEn: s.descEn,
          daysRemaining: diff < 0 ? 0 : diff,
          gregorianDate: target,
          isToday: diff == 0,
        ),
      );
    }

    final whiteDay = _findNextWhiteDay(base, hijriOffset);
    final whiteDiff = whiteDay.difference(base).inDays;
    list.add(
      IslamicOccasion(
        id: 'white_days',
        titleAr: 'الأيام البيض (١٣–١٤–١٥)',
        titleEn: 'White Days Fasting (13–15)',
        descAr: 'صيامها كصيام الدهر',
        descEn: 'Fasting 3 days each Hijri month',
        daysRemaining: whiteDiff < 0 ? 0 : whiteDiff,
        gregorianDate: whiteDay,
        isToday: isWhiteDay(base, hijriOffset: hijriOffset),
      ),
    );

    list.sort((a, b) => a.daysRemaining.compareTo(b.daysRemaining));
    return list;
  }
}

class ZakatResult {
  final double pureGoldGrams;
  final double totalAssets;
  final double netZakatable;
  final double nisabValue;
  final bool isDue;
  final double zakatDue;

  const ZakatResult({
    required this.pureGoldGrams,
    required this.totalAssets,
    required this.netZakatable,
    required this.nisabValue,
    required this.isDue,
    required this.zakatDue,
  });
}

class ZakatCalculator {
  ZakatCalculator._();

  static const double goldNisabGrams = 85.0;
  static const double zakatRate = 0.025;

  static ZakatResult calculate({
    double cash = 0,
    double gold24g = 0,
    double gold21g = 0,
    double gold18g = 0,
    double silverG = 0,
    double stocks = 0,
    double debts = 0,
    double gold24PricePerGram = 325.0,
    double silverPricePerGram = 3.8,
  }) {
    final pureGold = math.max(0.0, gold24g) +
        math.max(0.0, gold21g) * (21.0 / 24.0) +
        math.max(0.0, gold18g) * (18.0 / 24.0);
    final goldValue = pureGold * math.max(0.0, gold24PricePerGram);
    final silverValue =
        math.max(0.0, silverG) * math.max(0.0, silverPricePerGram);
    final total = math.max(0.0, cash) +
        goldValue +
        silverValue +
        math.max(0.0, stocks);
    final net = math.max(0.0, total - math.max(0.0, debts));
    final nisab = goldNisabGrams * math.max(0.0, gold24PricePerGram);
    final due = nisab > 0 && net >= nisab;
    return ZakatResult(
      pureGoldGrams: pureGold,
      totalAssets: total,
      netZakatable: net,
      nisabValue: nisab,
      isDue: due,
      zakatDue: due ? net * zakatRate : 0.0,
    );
  }
}
