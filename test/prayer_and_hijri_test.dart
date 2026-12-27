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
        reason: '${schedule.entries[i].name} must precede ${schedule.entries[i + 1].name}',
      );
    }
    expect(schedule.tomorrowFajr.isAfter(schedule.timeFor(PrayerName.isha)), isTrue);
  });

  test('Qibla bearing is accurate for Riyadh and London', () {
    final riyadhQibla = service.qiblaBearing(
      CityOption.riyadh.latitude,
      CityOption.riyadh.longitude,
    );
    // Makkah is roughly WSW of Riyadh (~244°)
    expect(riyadhQibla, inInclusiveRange(238, 250));

    final londonQibla = service.qiblaBearing(51.5074, -0.1278);
    // Makkah is SE of London (~119°)
    expect(londonQibla, inInclusiveRange(115, 124));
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
