import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/models/prayer_models.dart';
import 'package:sakina/services/hijri_service.dart';
import 'package:sakina/services/prayer_service.dart';

void main() {
  final service = PrayerService();

  test('offline Umm Al-Qura prayer times are strictly chronological', () {
    final schedule = service.calculateOffline(
      date: DateTime(2026, 12, 27),
      latitude: CityOption.riyadh.latitude,
      longitude: CityOption.riyadh.longitude,
      method: CalculationMethodOption.byId('umm_al_qura'),
    );

    expect(schedule.entries.length, 6);
    for (int i = 0; i < schedule.entries.length - 1; i++) {
      expect(
        schedule.entries[i].time.isBefore(schedule.entries[i + 1].time),
        isTrue,
        reason:
            '${schedule.entries[i].name} must precede ${schedule.entries[i + 1].name}',
      );
    }
    expect(
      schedule.tomorrowFajr.isAfter(schedule.timeFor(PrayerName.isha)),
      isTrue,
    );
  });

  test('offline Umm Al-Qura applies 120-minute Isha interval in Ramadan', () {
    final ramadanDay = DateTime(2027, 2, 20);
    expect(HijriService.getHijriDate(ramadanDay).hMonth, 9);

    final schedule = service.calculateOffline(
      date: ramadanDay,
      latitude: CityOption.riyadh.latitude,
      longitude: CityOption.riyadh.longitude,
      method: CalculationMethodOption.byId('umm_al_qura'),
    );

    final diffMinutes = schedule
        .timeFor(PrayerName.isha)
        .difference(schedule.timeFor(PrayerName.maghrib))
        .inMinutes;
    expect(diffMinutes, inInclusiveRange(119, 121));
  });

  test('parses official KACST Umm Al-Qura GetPrayerByDuration JSON accurately',
      () {
    final samplePayload = [
      {
        'date': '2026-12-26T00:00:00',
        'prayerTimes': {
          'fajr': '05:12',
          'sunrise': '06:35',
          'dhuhr': '11:54',
          'asr': '14:53',
          'maghrib': '17:13',
          'isha': '18:43',
        },
      },
      {
        'date': '2026-12-27T00:00:00',
        'prayerTimes': {
          'fajr': '05:13',
          'sunrise': '06:35',
          'dhuhr': '11:55',
          'asr': '14:53',
          'maghrib': '17:13',
          'isha': '18:43',
        },
      },
      {
        'date': '2026-12-28T00:00:00',
        'prayerTimes': {
          'fajr': '05:13',
          'sunrise': '06:36',
          'dhuhr': '11:55',
          'asr': '14:54',
          'maghrib': '17:14',
          'isha': '18:44',
        },
      },
    ];

    final parsed = PrayerService.parseUmmAlQuraDurationList(
      samplePayload,
      offlineFallbackFor: (d) => service.calculateOffline(
        date: d,
        latitude: CityOption.riyadh.latitude,
        longitude: CityOption.riyadh.longitude,
        method: CalculationMethodOption.byId('umm_al_qura'),
      ),
    );

    expect(parsed.length, 3);
    final today = parsed[1];
    expect(today.source, 'ummulqura');
    expect(today.timeFor(PrayerName.fajr), DateTime(2026, 12, 27, 5, 13));
    expect(today.timeFor(PrayerName.sunrise), DateTime(2026, 12, 27, 6, 35));
    expect(today.timeFor(PrayerName.dhuhr), DateTime(2026, 12, 27, 11, 55));
    expect(today.timeFor(PrayerName.asr), DateTime(2026, 12, 27, 14, 53));
    expect(today.timeFor(PrayerName.maghrib), DateTime(2026, 12, 27, 17, 13));
    expect(today.timeFor(PrayerName.isha), DateTime(2026, 12, 27, 18, 43));
    expect(today.yesterdayIsha, DateTime(2026, 12, 26, 18, 43));
    expect(today.tomorrowFajr, DateTime(2026, 12, 28, 5, 13));
  });

  test('CityOption.presets includes major Saudi cities across all regions', () {
    final namesAr = CityOption.presets.map((c) => c.nameAr).toSet();
    for (final city in [
      'الرياض',
      'مكة المكرمة',
      'المدينة المنورة',
      'جدة',
      'الدمام',
      'الخبر',
      'الطائف',
      'أبها',
      'خميس مشيط',
      'تبوك',
      'بريدة',
      'حائل',
      'الأحساء (الهفوف)',
      'نجران',
      'جازان',
      'ينبع',
      'الجبيل',
      'الباحة',
      'سكاكا',
      'عرعر',
    ]) {
      expect(namesAr.contains(city), isTrue, reason: 'Missing city: $city');
    }
  });

  test('WGS-84 Vincenty Qibla bearing is exact for major cities', () {
    final riyadhQibla = service.qiblaBearing(
      CityOption.riyadh.latitude,
      CityOption.riyadh.longitude,
    );
    // Riyadh -> Kaaba ~244.6°
    expect(riyadhQibla, inInclusiveRange(243.0, 246.5));

    final jeddahQibla = service.qiblaBearing(21.4858, 39.1925);
    // Jeddah -> Kaaba ~96.2°
    expect(jeddahQibla, inInclusiveRange(94.5, 98.5));

    final madinahQibla = service.qiblaBearing(24.4672, 39.6111);
    // Madinah -> Kaaba ~176.2°
    expect(madinahQibla, inInclusiveRange(174.5, 178.5));

    final londonQibla = service.qiblaBearing(51.5074, -0.1278);
    // London -> Kaaba ~118.9°
    expect(londonQibla, inInclusiveRange(117.5, 120.5));

    final nyQibla = service.qiblaBearing(40.7128, -74.0060);
    // New York -> Kaaba ~58.5°
    expect(nyQibla, inInclusiveRange(57.0, 60.0));

    final ray = service.qiblaGeodesicRay(
      CityOption.riyadh.latitude,
      CityOption.riyadh.longitude,
      lengthMeters: 250,
      steps: 8,
    );
    expect(ray.length, 9);
    expect(ray.first.lat, closeTo(CityOption.riyadh.latitude, 1e-6));
    expect(ray.last.lat, lessThan(CityOption.riyadh.latitude));
    expect(ray.last.lng, lessThan(CityOption.riyadh.longitude));
  });

  test('Hijri date responds to manual day offset', () {
    final base = DateTime(2026, 12, 27);
    final h0 = HijriService.getHijriDate(base, offsetDays: 0);
    final hPlus1 = HijriService.getHijriDate(base, offsetDays: 1);
    final hMinus1 = HijriService.getHijriDate(base, offsetDays: -1);

    expect(hPlus1.hDay == h0.hDay && hPlus1.hMonth == h0.hMonth, isFalse);
    expect(hMinus1.hDay == h0.hDay && hMinus1.hMonth == h0.hMonth, isFalse);
    expect(HijriService.formatHijri(base, isArabic: true).contains('هـ'), isTrue);
    expect(HijriService.formatHijri(base, isArabic: false).contains('AH'), isTrue);
  });
}
