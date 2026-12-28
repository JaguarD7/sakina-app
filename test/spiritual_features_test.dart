import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/models/prayer_models.dart';
import 'package:sakina/data/models/spiritual_models.dart';
import 'package:sakina/data/repositories/names_of_allah_repository.dart';
import 'package:sakina/data/repositories/ruqyah_repository.dart';

void main() {
  group('NamesOfAllahRepository', () {
    test('contains all 99 numbered Names with non-empty fields', () {
      expect(NamesOfAllahRepository.all.length, 99);
      for (var i = 0; i < NamesOfAllahRepository.all.length; i++) {
        final item = NamesOfAllahRepository.all[i];
        expect(item.number, i + 1);
        expect(item.arabic.trim(), isNotEmpty);
        expect(item.transliteration.trim(), isNotEmpty);
        expect(item.meaningAr.trim(), isNotEmpty);
        expect(item.meaningEn.trim(), isNotEmpty);
        expect(item.duaAr.trim(), isNotEmpty);
      }
    });
  });

  group('RuqyahRepository', () {
    test('contains non-empty verified Quranic and Prophetic Ruqyah items', () {
      expect(RuqyahRepository.quranic, isNotEmpty);
      expect(RuqyahRepository.prophetic, isNotEmpty);

      for (final item in [
        ...RuqyahRepository.quranic,
        ...RuqyahRepository.prophetic,
      ]) {
        expect(item.id.trim(), isNotEmpty);
        expect(item.titleAr.trim(), isNotEmpty);
        expect(item.titleEn.trim(), isNotEmpty);
        expect(item.arabicText.trim(), isNotEmpty);
        expect(item.englishText.trim(), isNotEmpty);
        expect(item.reference.trim(), isNotEmpty);
        expect(item.targetCount, greaterThan(0));
      }
    });
  });

  group('SpiritualTimeCalculator', () {
    test('computes ordered Nafilah and Ramadan timings', () {
      final date = DateTime(2026, 12, 28);
      final fajr = DateTime(2026, 12, 28, 5, 10);
      final tomorrowFajr = DateTime(2026, 12, 29, 5, 11);
      final schedule = DayPrayerSchedule(
        date: date,
        entries: [
          PrayerTimeEntry(name: PrayerName.fajr, time: fajr),
          PrayerTimeEntry(
            name: PrayerName.sunrise,
            time: DateTime(2026, 12, 28, 6, 35),
          ),
          PrayerTimeEntry(
            name: PrayerName.dhuhr,
            time: DateTime(2026, 12, 28, 12, 0),
          ),
          PrayerTimeEntry(
            name: PrayerName.asr,
            time: DateTime(2026, 12, 28, 14, 58),
          ),
          PrayerTimeEntry(
            name: PrayerName.maghrib,
            time: DateTime(2026, 12, 28, 17, 15),
          ),
          PrayerTimeEntry(
            name: PrayerName.isha,
            time: DateTime(2026, 12, 28, 18, 45),
          ),
        ],
        tomorrowFajr: tomorrowFajr,
        yesterdayIsha: DateTime(2026, 12, 27, 18, 44),
        source: 'offline',
      );

      final times = SpiritualTimeCalculator.compute(
        schedule,
        tomorrowFajr: tomorrowFajr,
      );

      expect(times.imsak.isBefore(schedule.timeFor(PrayerName.fajr)), isTrue);
      expect(times.duhaStart.isBefore(times.duhaEnd), isTrue);
      expect(
        times.islamicMidnight.isAfter(schedule.timeFor(PrayerName.maghrib)),
        isTrue,
      );
      expect(times.islamicMidnight.isBefore(times.lastThirdStart), isTrue);
      expect(times.lastThirdStart.isBefore(tomorrowFajr), isTrue);
      expect(
        times.fridayLastHourStart.isBefore(schedule.timeFor(PrayerName.maghrib)),
        isTrue,
      );
    });
  });

  group('IslamicOccasionCalculator', () {
    test('returns sorted non-empty upcoming occasions with non-negative days', () {
      final list = IslamicOccasionCalculator.upcoming(DateTime(2026, 12, 28));
      expect(list, isNotEmpty);
      for (final occasion in list) {
        expect(occasion.daysRemaining, greaterThanOrEqualTo(0));
        expect(occasion.titleAr.trim(), isNotEmpty);
        expect(occasion.titleEn.trim(), isNotEmpty);
      }
      for (var i = 1; i < list.length; i++) {
        expect(
          list[i].daysRemaining,
          greaterThanOrEqualTo(list[i - 1].daysRemaining),
        );
      }
    });
  });

  group('ZakatCalculator', () {
    test('returns zero below Nisab and exact 2.5% above Nisab', () {
      final below = ZakatCalculator.calculate(
        cash: 10000,
        gold24PricePerGram: 325.0,
      );
      expect(below.isDue, isFalse);
      expect(below.zakatDue, 0.0);

      final above = ZakatCalculator.calculate(
        cash: 50000,
        debts: 10000,
        gold24PricePerGram: 325.0,
      );
      expect(above.netZakatable, 40000.0);
      expect(above.isDue, isTrue);
      expect(above.zakatDue, closeTo(1000.0, 0.0001));
    });

    test('converts 21k gold grams using 21/24 purity factor', () {
      final res = ZakatCalculator.calculate(
        gold21g: 100,
        gold24PricePerGram: 300.0,
      );
      expect(res.pureGoldGrams, closeTo(100 * (21.0 / 24.0), 0.0001));
      expect(res.isDue, isTrue);
      expect(
        res.zakatDue,
        closeTo(100 * (21.0 / 24.0) * 300.0 * 0.025, 0.0001),
      );
    });
  });

  group('KhatmahPlan', () {
    test('computes daily and per-prayer page targets for 30-day plan', () {
      final plan = KhatmahPlan(
        targetDays: 30,
        startDate: DateTime(2026, 12, 28),
      );
      expect(plan.pagesPerDay, 21);
      expect(plan.pagesPerPrayer, 5);
      expect(plan.remainingPages, 604);
      expect(plan.isCompleted, isFalse);
    });
  });
}
