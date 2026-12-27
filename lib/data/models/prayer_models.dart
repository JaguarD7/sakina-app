import 'package:adhan_dart/adhan_dart.dart';

enum PrayerName { fajr, sunrise, dhuhr, asr, maghrib, isha }

extension PrayerNameX on PrayerName {
  String label({required bool isArabic}) {
    switch (this) {
      case PrayerName.fajr:
        return isArabic ? 'الفجر' : 'Fajr';
      case PrayerName.sunrise:
        return isArabic ? 'الشروق' : 'Sunrise';
      case PrayerName.dhuhr:
        return isArabic ? 'الظهر' : 'Dhuhr';
      case PrayerName.asr:
        return isArabic ? 'العصر' : 'Asr';
      case PrayerName.maghrib:
        return isArabic ? 'المغرب' : 'Maghrib';
      case PrayerName.isha:
        return isArabic ? 'العشاء' : 'Isha';
    }
  }

  bool get isObligatory => this != PrayerName.sunrise;
}

enum PrayerAlertMode { adhan, takbeer, notification, silent }

extension PrayerAlertModeX on PrayerAlertMode {
  String label({required bool isArabic}) {
    switch (this) {
      case PrayerAlertMode.adhan:
        return isArabic ? 'أذان' : 'Adhan';
      case PrayerAlertMode.takbeer:
        return isArabic ? 'تكبير' : 'Takbeer';
      case PrayerAlertMode.notification:
        return isArabic ? 'إشعار' : 'Alert';
      case PrayerAlertMode.silent:
        return isArabic ? 'صامت' : 'Silent';
    }
  }

  static PrayerAlertMode fromName(String? value) {
    return PrayerAlertMode.values.firstWhere(
      (e) => e.name == value,
      orElse: () => PrayerAlertMode.notification,
    );
  }
}

class CalculationMethodOption {
  final String id;
  final String nameAr;
  final String nameEn;
  final int alAdhanMethodId;

  const CalculationMethodOption({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.alAdhanMethodId,
  });

  String label({required bool isArabic}) => isArabic ? nameAr : nameEn;

  CalculationParameters toAdhanParameters() {
    switch (id) {
      case 'umm_al_qura':
        return CalculationMethodParameters.ummAlQura();
      case 'mwl':
        return CalculationMethodParameters.muslimWorldLeague();
      case 'egyptian':
        return CalculationMethodParameters.egyptian();
      case 'isna':
        return CalculationMethodParameters.northAmerica();
      case 'karachi':
        return CalculationMethodParameters.karachi();
      case 'dubai':
        return CalculationMethodParameters.dubai();
      default:
        return CalculationMethodParameters.ummAlQura();
    }
  }

  static const List<CalculationMethodOption> all = [
    CalculationMethodOption(
      id: 'umm_al_qura',
      nameAr: 'أم القرى (مكة المكرمة)',
      nameEn: 'Umm Al-Qura University, Makkah',
      alAdhanMethodId: 4,
    ),
    CalculationMethodOption(
      id: 'mwl',
      nameAr: 'رابطة العالم الإسلامي',
      nameEn: 'Muslim World League (MWL)',
      alAdhanMethodId: 3,
    ),
    CalculationMethodOption(
      id: 'egyptian',
      nameAr: 'الهيئة المصرية العامة للمساحة',
      nameEn: 'Egyptian General Authority of Survey',
      alAdhanMethodId: 5,
    ),
    CalculationMethodOption(
      id: 'isna',
      nameAr: 'أمريكا الشمالية (ISNA)',
      nameEn: 'Islamic Society of North America',
      alAdhanMethodId: 2,
    ),
    CalculationMethodOption(
      id: 'karachi',
      nameAr: 'جامعة العلوم الإسلامية بكراتشي',
      nameEn: 'University of Islamic Sciences, Karachi',
      alAdhanMethodId: 1,
    ),
    CalculationMethodOption(
      id: 'dubai',
      nameAr: 'دبي (الإمارات العربية المتحدة)',
      nameEn: 'Dubai (UAE)',
      alAdhanMethodId: 16,
    ),
  ];

  static CalculationMethodOption byId(String id) => all.firstWhere(
        (m) => m.id == id,
        orElse: () => all.first,
      );
}

class CityOption {
  final String nameAr;
  final String nameEn;
  final String countryAr;
  final String countryEn;
  final double latitude;
  final double longitude;

  const CityOption({
    required this.nameAr,
    required this.nameEn,
    required this.countryAr,
    required this.countryEn,
    required this.latitude,
    required this.longitude,
  });

  String label({required bool isArabic}) => isArabic ? nameAr : nameEn;
  String fullLabel({required bool isArabic}) =>
      isArabic ? '$nameAr، $countryAr' : '$nameEn, $countryEn';

  static const CityOption defaultCity = riyadh;

  static const CityOption riyadh = CityOption(
    nameAr: 'الرياض',
    nameEn: 'Riyadh',
    countryAr: 'السعودية',
    countryEn: 'Saudi Arabia',
    latitude: 24.7136,
    longitude: 46.6753,
  );

  static const List<CityOption> presets = [
    riyadh,
    CityOption(
      nameAr: 'مكة المكرمة',
      nameEn: 'Makkah',
      countryAr: 'السعودية',
      countryEn: 'Saudi Arabia',
      latitude: 21.4225,
      longitude: 39.8262,
    ),
    CityOption(
      nameAr: 'المدينة المنورة',
      nameEn: 'Madinah',
      countryAr: 'السعودية',
      countryEn: 'Saudi Arabia',
      latitude: 24.4672,
      longitude: 39.6112,
    ),
    CityOption(
      nameAr: 'جدة',
      nameEn: 'Jeddah',
      countryAr: 'السعودية',
      countryEn: 'Saudi Arabia',
      latitude: 21.4858,
      longitude: 39.1925,
    ),
    CityOption(
      nameAr: 'الدمام',
      nameEn: 'Dammam',
      countryAr: 'السعودية',
      countryEn: 'Saudi Arabia',
      latitude: 26.4207,
      longitude: 50.0888,
    ),
    CityOption(
      nameAr: 'دبي',
      nameEn: 'Dubai',
      countryAr: 'الإمارات',
      countryEn: 'UAE',
      latitude: 25.2048,
      longitude: 55.2708,
    ),
    CityOption(
      nameAr: 'الدوحة',
      nameEn: 'Doha',
      countryAr: 'قطر',
      countryEn: 'Qatar',
      latitude: 25.2854,
      longitude: 51.5310,
    ),
    CityOption(
      nameAr: 'الكويت',
      nameEn: 'Kuwait City',
      countryAr: 'الكويت',
      countryEn: 'Kuwait',
      latitude: 29.3759,
      longitude: 47.9774,
    ),
    CityOption(
      nameAr: 'القاهرة',
      nameEn: 'Cairo',
      countryAr: 'مصر',
      countryEn: 'Egypt',
      latitude: 30.0444,
      longitude: 31.2357,
    ),
    CityOption(
      nameAr: 'عمّان',
      nameEn: 'Amman',
      countryAr: 'الأردن',
      countryEn: 'Jordan',
      latitude: 31.9539,
      longitude: 35.9106,
    ),
    CityOption(
      nameAr: 'إسطنبول',
      nameEn: 'Istanbul',
      countryAr: 'تركيا',
      countryEn: 'Turkey',
      latitude: 41.0082,
      longitude: 28.9784,
    ),
    CityOption(
      nameAr: 'لندن',
      nameEn: 'London',
      countryAr: 'المملكة المتحدة',
      countryEn: 'United Kingdom',
      latitude: 51.5074,
      longitude: -0.1278,
    ),
    CityOption(
      nameAr: 'نيويورك',
      nameEn: 'New York',
      countryAr: 'الولايات المتحدة',
      countryEn: 'United States',
      latitude: 40.7128,
      longitude: -74.0060,
    ),
    CityOption(
      nameAr: 'كوالالمبور',
      nameEn: 'Kuala Lumpur',
      countryAr: 'ماليزيا',
      countryEn: 'Malaysia',
      latitude: 3.1390,
      longitude: 101.6869,
    ),
    CityOption(
      nameAr: 'جاكرتا',
      nameEn: 'Jakarta',
      countryAr: 'إندونيسيا',
      countryEn: 'Indonesia',
      latitude: -6.2088,
      longitude: 106.8456,
    ),
  ];
}

class PrayerTimeEntry {
  final PrayerName name;
  final DateTime time;

  const PrayerTimeEntry({required this.name, required this.time});

  Map<String, dynamic> toJson() => {
        'name': name.name,
        'time': time.toIso8601String(),
      };

  factory PrayerTimeEntry.fromJson(Map<String, dynamic> json) => PrayerTimeEntry(
        name: PrayerName.values.firstWhere(
          (e) => e.name == json['name'],
          orElse: () => PrayerName.fajr,
        ),
        time: DateTime.parse(json['time'] as String),
      );
}

class DayPrayerSchedule {
  final DateTime date;
  final List<PrayerTimeEntry> entries;
  final DateTime tomorrowFajr;
  final DateTime yesterdayIsha;
  final String source; // 'aladhan' or 'offline'

  const DayPrayerSchedule({
    required this.date,
    required this.entries,
    required this.tomorrowFajr,
    required this.yesterdayIsha,
    required this.source,
  });

  DateTime timeFor(PrayerName prayer) =>
      entries.firstWhere((e) => e.name == prayer).time;

  PrayerTimeEntry nextPrayerFrom(DateTime now) {
    for (final entry in entries) {
      if (entry.name.isObligatory && entry.time.isAfter(now)) {
        return entry;
      }
    }
    return PrayerTimeEntry(name: PrayerName.fajr, time: tomorrowFajr);
  }

  DateTime previousPrayerTimeFrom(DateTime now) {
    DateTime prev = yesterdayIsha;
    for (final entry in entries) {
      if (entry.name.isObligatory && !entry.time.isAfter(now)) {
        prev = entry.time;
      }
    }
    return prev;
  }

  double progressToNext(DateTime now) {
    final next = nextPrayerFrom(now).time;
    final prev = previousPrayerTimeFrom(now);
    final total = next.difference(prev).inSeconds;
    if (total <= 0) return 0;
    final elapsed = now.difference(prev).inSeconds;
    return (elapsed / total).clamp(0.0, 1.0);
  }

  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String(),
        'entries': entries.map((e) => e.toJson()).toList(),
        'tomorrowFajr': tomorrowFajr.toIso8601String(),
        'yesterdayIsha': yesterdayIsha.toIso8601String(),
        'source': source,
      };

  factory DayPrayerSchedule.fromJson(Map<String, dynamic> json) =>
      DayPrayerSchedule(
        date: DateTime.parse(json['date'] as String),
        entries: (json['entries'] as List<dynamic>)
            .map((e) => PrayerTimeEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
        tomorrowFajr: DateTime.parse(json['tomorrowFajr'] as String),
        yesterdayIsha: DateTime.parse(json['yesterdayIsha'] as String),
        source: json['source'] as String? ?? 'offline',
      );
}
