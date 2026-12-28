import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/core/theme/app_colors.dart';
import 'package:sakina/core/theme/app_theme.dart';
import 'package:sakina/data/models/prayer_models.dart';
import 'package:sakina/data/models/spiritual_models.dart';
import 'package:sakina/data/repositories/hadith_repository.dart';
import 'package:sakina/data/repositories/mood_remedy_repository.dart';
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

  group('HadithRepository', () {
    test('contains 24 unique authenticated bilingual Hadiths', () {
      expect(HadithRepository.all.length, 24);
      final ids = <String>{};
      for (final h in HadithRepository.all) {
        expect(ids.add(h.id), isTrue, reason: 'Duplicate id: ${h.id}');
        expect(h.arabicText.trim(), isNotEmpty);
        expect(h.englishText.trim(), isNotEmpty);
        expect(h.narratorAr.trim(), isNotEmpty);
        expect(h.narratorEn.trim(), isNotEmpty);
        expect(h.sourceAr.trim(), isNotEmpty);
        expect(h.sourceEn.trim(), isNotEmpty);
        expect(h.benefitAr.trim(), isNotEmpty);
        expect(h.benefitEn.trim(), isNotEmpty);
      }
    });

    test('dailyHadith and diacritic-insensitive search work accurately', () {
      final daily = HadithRepository.dailyHadith(DateTime(2026, 12, 28));
      expect(daily.id, isNotEmpty);

      final hits = HadithRepository.search('النيات');
      expect(hits, isNotEmpty);
      expect(hits.first.id, 'h01');

      final dhikrHits = HadithRepository.byCategory(HadithCategory.dhikr);
      expect(dhikrHits, isNotEmpty);
    });
  });

  group('MoodRemedyRepository', () {
    test('contains 8 unique entries with non-empty fields and positive target', () {
      expect(MoodRemedyRepository.all.length, 8);
      final ids = <String>{};
      for (final item in MoodRemedyRepository.all) {
        expect(ids.add(item.id), isTrue, reason: 'Duplicate id: ${item.id}');
        expect(item.titleAr.trim(), isNotEmpty);
        expect(item.titleEn.trim(), isNotEmpty);
        expect(item.subtitleAr.trim(), isNotEmpty);
        expect(item.subtitleEn.trim(), isNotEmpty);
        expect(item.ayahAr.trim(), isNotEmpty);
        expect(item.ayahRefAr.trim(), isNotEmpty);
        expect(item.ayahRefEn.trim(), isNotEmpty);
        expect(item.duaAr.trim(), isNotEmpty);
        expect(item.duaEn.trim(), isNotEmpty);
        expect(item.duaSourceAr.trim(), isNotEmpty);
        expect(item.duaSourceEn.trim(), isNotEmpty);
        expect(item.dhikrAr.trim(), isNotEmpty);
        expect(item.dhikrTarget, greaterThan(0));
      }
      expect(MoodRemedyRepository.byId('unknown').id, 'anxiety');
    });
  });

  group('AppThemeStyle & SakinaPalette', () {
    test('resolves all 4 theme styles in light and dark modes with extension attached', () {
      expect(AppThemeStyle.values.length, 4);
      expect(AppThemeStyleX.fromId('rose'), AppThemeStyle.rose);
      expect(AppThemeStyleX.fromId('lavender'), AppThemeStyle.lavender);
      expect(AppThemeStyleX.fromId('sapphire'), AppThemeStyle.sapphire);
      expect(AppThemeStyleX.fromId('emerald'), AppThemeStyle.emerald);
      expect(AppThemeStyleX.fromId('unknown_style'), AppThemeStyle.emerald);

      for (final style in AppThemeStyle.values) {
        final lightP = SakinaPalette.resolve(style, isDark: false);
        final darkP = SakinaPalette.resolve(style, isDark: true);
        expect(lightP.isDark, isFalse);
        expect(darkP.isDark, isTrue);
        expect(lightP.style, style);
        expect(darkP.style, style);

        final lightTheme = AppTheme.buildLightTheme(isArabic: true, style: style);
        final darkTheme = AppTheme.buildDarkTheme(isArabic: false, style: style);
        expect(lightTheme.extension<SakinaPalette>(), isNotNull);
        expect(darkTheme.extension<SakinaPalette>(), isNotNull);
      }

      // Preserve classic emerald dark background expected by existing widgets/tests
      final emeraldDark =
          SakinaPalette.resolve(AppThemeStyle.emerald, isDark: true);
      expect(emeraldDark.bg, AppColors.nightBg);
      expect(emeraldDark.card, AppColors.nightCard);
    });
  });
}
