import '../l10n/app_strings.dart';

/// Utilities for Arabic numerals, diacritic-insensitive search, and time formatting.
class ArabicUtils {
  ArabicUtils._();

  static const List<String> _easternDigits = [
    '٠',
    '١',
    '٢',
    '٣',
    '٤',
    '٥',
    '٦',
    '٧',
    '٨',
    '٩',
  ];

  /// Converts ASCII digits to Eastern Arabic-Indic digits when [arabic] is true.
  static String formatDigits(String input, {bool arabic = true}) {
    if (!arabic) return input;
    final buffer = StringBuffer();
    for (final codeUnit in input.codeUnits) {
      if (codeUnit >= 48 && codeUnit <= 57) {
        buffer.write(_easternDigits[codeUnit - 48]);
      } else {
        buffer.writeCharCode(codeUnit);
      }
    }
    return buffer.toString();
  }

  static String formatInt(int value, {bool arabic = true}) =>
      formatDigits(value.toString(), arabic: arabic);

  /// Removes Arabic tashkeel/diacritics, Quranic annotation marks, and
  /// normalizes alef/ya/ta-marbuta forms for instant forgiving search.
  static String normalizeArabic(String input) {
    final cleaned = input
        // Remove tashkeel, tatweel, and Quranic stop/annotation marks
        .replaceAll(RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640\uFEFF]'), '')
        // Normalize alef variants (including alef wasla ٱ)
        .replaceAll(RegExp(r'[أإآٱ]'), 'ا')
        // Normalize alef maksura and ya
        .replaceAll('ى', 'ي')
        // Normalize ta marbuta to ha
        .replaceAll('ة', 'ه')
        // Normalize hamza carriers
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .trim()
        .toLowerCase();
    return cleaned;
  }

  /// Formats a [DateTime] clock value as e.g. `03:42 م` or `03:42 PM`.
  static String formatTime(DateTime dt, {required bool isArabic}) {
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final h = hour12.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    final suffix = isArabic ? (dt.hour < 12 ? 'ص' : 'م') : (dt.hour < 12 ? 'AM' : 'PM');
    return isArabic ? '${formatDigits('$h:$m', arabic: true)} $suffix' : '$h:$m $suffix';
  }

  /// Formats a countdown string such as "باقي ٣٨ دقيقة على صلاة العصر" or "in 38 min".
  static String formatRemainingDuration(
    Duration remaining, {
    required bool isArabic,
  }) {
    final totalMinutes = remaining.inMinutes.clamp(0, 24 * 60);
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;

    if (!isArabic) {
      if (hours == 0 && minutes == 0) return 'Now';
      if (hours == 0) return '${minutes}m';
      if (minutes == 0) return '${hours}h';
      return '${hours}h ${minutes}m';
    }

    if (hours == 0 && minutes == 0) {
      return 'أقل من دقيقة';
    }
    if (hours == 0) {
      if (minutes == 1) return 'دقيقة واحدة';
      if (minutes == 2) return 'دقيقتان';
      if (minutes <= 10) return '${formatInt(minutes)} دقائق';
      return '${formatInt(minutes)} دقيقة';
    }
    String hPart;
    if (hours == 1) {
      hPart = 'ساعة';
    } else if (hours == 2) {
      hPart = 'ساعتان';
    } else if (hours <= 10) {
      hPart = '${formatInt(hours)} ساعات';
    } else {
      hPart = '${formatInt(hours)} ساعة';
    }

    if (minutes == 0) return hPart;
    final mPart = minutes == 1
        ? 'دقيقة'
        : minutes == 2
            ? 'دقيقتان'
            : minutes <= 10
                ? '${formatInt(minutes)} دقائق'
                : '${formatInt(minutes)} دقيقة';
    return '$hPart و$mPart';
  }

  /// Formats `HH:MM:SS` countdown with tabular digits.
  static String formatCountdownClock(Duration d, {required bool isArabic}) {
    final safe = d.isNegative ? Duration.zero : d;
    final h = safe.inHours.toString().padLeft(2, '0');
    final m = (safe.inMinutes % 60).toString().padLeft(2, '0');
    final s = (safe.inSeconds % 60).toString().padLeft(2, '0');
    return formatDigits('$h:$m:$s', arabic: isArabic);
  }

  static String formatGregorianDate(DateTime dt, {required bool isArabic}) {
    final wd = isArabic
        ? AppStrings.weekdaysAr[(dt.weekday - 1).clamp(0, 6)]
        : AppStrings.weekdaysEn[(dt.weekday - 1).clamp(0, 6)];
    final mo = isArabic
        ? AppStrings.gregMonthsAr[(dt.month - 1).clamp(0, 11)]
        : AppStrings.gregMonthsEn[(dt.month - 1).clamp(0, 11)];
    if (isArabic) {
      return '$wd، ${formatInt(dt.day)} $mo ${formatInt(dt.year)}';
    }
    return '$wd, ${dt.day} $mo ${dt.year}';
  }

  /// Returns an ornamental ayah end marker like `﴿٢٨﴾`.
  static String formatAyahNumber(int number, {bool isArabic = true}) {
    return '﴿${formatInt(number, arabic: isArabic)}﴾';
  }

  /// Returns a serene time-of-day greeting.
  static String greeting(DateTime now, {required bool isArabic}) {
    final h = now.hour;
    if (h >= 4 && h < 12) {
      return isArabic ? 'صباح السكينة والبركة' : 'Blessed Morning of Serenity';
    } else if (h >= 12 && h < 16) {
      return isArabic ? 'طاب يومك بذكر الله' : 'Peaceful Afternoon';
    } else if (h >= 16 && h < 20) {
      return isArabic ? 'مساء الطمأنينة والسكينة' : 'Tranquil Evening';
    } else {
      return isArabic ? 'ليلة هادئة في ذكر الله' : 'Serene Night in Remembrance';
    }
  }
}
