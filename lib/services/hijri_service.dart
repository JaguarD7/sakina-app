import 'package:hijri/hijri_calendar.dart';

import '../core/l10n/app_strings.dart';
import '../core/utils/arabic_utils.dart';

/// Accurate Umm Al-Qura algorithmic Hijri calendar with manual offset (+/- 2 days).
class HijriService {
  HijriService._();

  static HijriCalendar getHijriDate(DateTime date, {int offsetDays = 0}) {
    final adjusted = date.add(Duration(days: offsetDays.clamp(-2, 2)));
    return HijriCalendar.fromDate(adjusted);
  }

  static String formatHijri(
    DateTime date, {
    int offsetDays = 0,
    required bool isArabic,
  }) {
    final h = getHijriDate(date, offsetDays: offsetDays);
    final monthIndex = (h.hMonth - 1).clamp(0, 11);
    if (isArabic) {
      final month = AppStrings.hijriMonthsAr[monthIndex];
      return '${ArabicUtils.formatInt(h.hDay)} $month ${ArabicUtils.formatInt(h.hYear)}هـ';
    } else {
      final month = AppStrings.hijriMonthsEn[monthIndex];
      return '${h.hDay} $month ${h.hYear} AH';
    }
  }
}
