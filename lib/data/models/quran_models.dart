import '../../core/utils/arabic_utils.dart';

class Ayah {
  final int numberInSurah;
  final int globalNumber;
  final int juz;
  final int page;
  final String text;
  final String normalizedText;

  Ayah({
    required this.numberInSurah,
    required this.globalNumber,
    required this.juz,
    required this.page,
    required this.text,
  }) : normalizedText = ArabicUtils.normalizeArabic(text);

  factory Ayah.fromJson(Map<String, dynamic> json) {
    return Ayah(
      numberInSurah: json['n'] as int,
      globalNumber: json['g'] as int,
      juz: json['j'] as int,
      page: json['p'] as int,
      text: json['t'] as String,
    );
  }
}

class Surah {
  final int number;
  final String name;
  final String englishName;
  final String englishTranslation;
  final String revelationType;
  final List<Ayah> ayahs;
  final String normalizedName;

  Surah({
    required this.number,
    required this.name,
    required this.englishName,
    required this.englishTranslation,
    required this.revelationType,
    required this.ayahs,
  }) : normalizedName = ArabicUtils.normalizeArabic(
          name.replaceFirst('سُورَةُ ', '').replaceFirst('سورة ', ''),
        );

  bool get isMeccan => revelationType.toLowerCase() == 'meccan';
  bool get showBasmalahHeader => number != 1 && number != 9;

  String get cleanArabicName =>
      name.replaceFirst('سُورَةُ ', '').replaceFirst('سورة ', '').trim();

  String revelationLabel({required bool isArabic}) => isArabic
      ? (isMeccan ? 'مكية' : 'مدنية')
      : (isMeccan ? 'Meccan' : 'Medinan');

  factory Surah.fromJson(Map<String, dynamic> json) {
    final rawAyahs = json['a'] as List<dynamic>;
    return Surah(
      number: json['n'] as int,
      name: json['name'] as String,
      englishName: json['en'] as String,
      englishTranslation: json['ent'] as String,
      revelationType: json['rev'] as String,
      ayahs: rawAyahs
          .map((e) => Ayah.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}

class JuzMeta {
  final int number;
  final String arabicName;
  final int startSurah;
  final int startAyah;

  const JuzMeta({
    required this.number,
    required this.arabicName,
    required this.startSurah,
    required this.startAyah,
  });

  static const List<JuzMeta> all = [
    JuzMeta(number: 1, arabicName: 'الم', startSurah: 1, startAyah: 1),
    JuzMeta(number: 2, arabicName: 'سيقول', startSurah: 2, startAyah: 142),
    JuzMeta(number: 3, arabicName: 'تلك الرسل', startSurah: 2, startAyah: 253),
    JuzMeta(number: 4, arabicName: 'لن تنالوا', startSurah: 3, startAyah: 93),
    JuzMeta(number: 5, arabicName: 'والمحصنات', startSurah: 4, startAyah: 24),
    JuzMeta(number: 6, arabicName: 'لا يحب الله', startSurah: 4, startAyah: 148),
    JuzMeta(number: 7, arabicName: 'وإذا سمعوا', startSurah: 5, startAyah: 82),
    JuzMeta(number: 8, arabicName: 'ولو أننا', startSurah: 6, startAyah: 111),
    JuzMeta(number: 9, arabicName: 'قال الملأ', startSurah: 7, startAyah: 88),
    JuzMeta(number: 10, arabicName: 'واعلموا', startSurah: 8, startAyah: 41),
    JuzMeta(number: 11, arabicName: 'يعتذرون', startSurah: 9, startAyah: 93),
    JuzMeta(number: 12, arabicName: 'وما من دابة', startSurah: 11, startAyah: 6),
    JuzMeta(number: 13, arabicName: 'وما أبرئ', startSurah: 12, startAyah: 53),
    JuzMeta(number: 14, arabicName: 'ربما', startSurah: 15, startAyah: 1),
    JuzMeta(number: 15, arabicName: 'سبحان الذي', startSurah: 17, startAyah: 1),
    JuzMeta(number: 16, arabicName: 'قال ألم', startSurah: 18, startAyah: 75),
    JuzMeta(number: 17, arabicName: 'اقترب للناس', startSurah: 21, startAyah: 1),
    JuzMeta(number: 18, arabicName: 'قد أفلح', startSurah: 23, startAyah: 1),
    JuzMeta(number: 19, arabicName: 'وقال الذين', startSurah: 25, startAyah: 21),
    JuzMeta(number: 20, arabicName: 'أمن خلق', startSurah: 27, startAyah: 56),
    JuzMeta(number: 21, arabicName: 'اتل ما أوحي', startSurah: 29, startAyah: 46),
    JuzMeta(number: 22, arabicName: 'ومن يقنت', startSurah: 33, startAyah: 31),
    JuzMeta(number: 23, arabicName: 'وما لي', startSurah: 36, startAyah: 28),
    JuzMeta(number: 24, arabicName: 'فمن أظلم', startSurah: 39, startAyah: 32),
    JuzMeta(number: 25, arabicName: 'إليه يرد', startSurah: 41, startAyah: 47),
    JuzMeta(number: 26, arabicName: 'حم', startSurah: 46, startAyah: 1),
    JuzMeta(number: 27, arabicName: 'قال فما خطبكم', startSurah: 51, startAyah: 31),
    JuzMeta(number: 28, arabicName: 'قد سمع الله', startSurah: 58, startAyah: 1),
    JuzMeta(number: 29, arabicName: 'تبارك الذي', startSurah: 67, startAyah: 1),
    JuzMeta(number: 30, arabicName: 'عم', startSurah: 78, startAyah: 1),
  ];
}

class QuranBookmark {
  final int surahNumber;
  final int ayahNumber;
  final String surahName;
  final String preview;
  final DateTime savedAt;

  const QuranBookmark({
    required this.surahNumber,
    required this.ayahNumber,
    required this.surahName,
    required this.preview,
    required this.savedAt,
  });

  String get id => '$surahNumber:$ayahNumber';

  Map<String, dynamic> toJson() => {
        'surahNumber': surahNumber,
        'ayahNumber': ayahNumber,
        'surahName': surahName,
        'preview': preview,
        'savedAt': savedAt.toIso8601String(),
      };

  factory QuranBookmark.fromJson(Map<String, dynamic> json) => QuranBookmark(
        surahNumber: json['surahNumber'] as int,
        ayahNumber: json['ayahNumber'] as int,
        surahName: json['surahName'] as String,
        preview: json['preview'] as String,
        savedAt: DateTime.tryParse(json['savedAt'] as String? ?? '') ?? DateTime.now(),
      );
}

enum QariCategory { haramain, gulf, egypt }

extension QariCategoryX on QariCategory {
  String label({required bool isArabic}) {
    switch (this) {
      case QariCategory.haramain:
        return isArabic ? 'أئمة الحرمين الشريفين' : 'Imams of the Two Holy Mosques';
      case QariCategory.gulf:
        return isArabic ? 'قرّاء الخليج والجزيرة' : 'Gulf & Arabian Peninsula';
      case QariCategory.egypt:
        return isArabic ? 'المدرسة المصرية العريقة' : 'Classic Egyptian Masters';
    }
  }

  String shortLabel({required bool isArabic}) {
    switch (this) {
      case QariCategory.haramain:
        return isArabic ? 'أئمة الحرمين' : 'Haramain';
      case QariCategory.gulf:
        return isArabic ? 'الخليج والجزيرة' : 'Gulf & KSA';
      case QariCategory.egypt:
        return isArabic ? 'المدرسة المصرية' : 'Egyptian';
    }
  }

  String subtitle({required bool isArabic}) {
    switch (this) {
      case QariCategory.haramain:
        return isArabic
            ? 'أئمة المسجد الحرام والمسجد النبوي'
            : 'Recitations from Makkah & Madinah';
      case QariCategory.gulf:
        return isArabic
            ? 'تلاوات خاشعة من السعودية والكويت'
            : 'Soulful voices from Saudi Arabia & Kuwait';
      case QariCategory.egypt:
        return isArabic
            ? 'رواد دولة التلاوة المصرية الأصيلة'
            : 'Timeless legends of Quranic recitation';
    }
  }
}

class QariVoice {
  final String id;
  final String nameAr;
  final String nameEn;
  final String styleAr;
  final QariCategory category;
  final String originAr;
  final String originEn;
  final String surahAudioBaseUrl;
  final String? islamicNetworkBitrate;
  final String? everyAyahFolder;

  const QariVoice({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    this.styleAr = 'مرتّل',
    required this.category,
    required this.originAr,
    required this.originEn,
    required this.surahAudioBaseUrl,
    this.islamicNetworkBitrate,
    this.everyAyahFolder,
  });

  static const String defaultId = 'ar.alafasy';

  String origin({required bool isArabic}) => isArabic ? originAr : originEn;

  /// Full continuous Surah MP3 stream (single file per Surah, zero gaps between Ayahs).
  String surahAudioUrlFor(int surahNumber) {
    final s = surahNumber.toString().padLeft(3, '0');
    return '$surahAudioBaseUrl$s.mp3';
  }

  String audioUrlFor(int surahNumber, int ayahNumber, int globalAyahNumber) {
    if (everyAyahFolder != null) {
      final s = surahNumber.toString().padLeft(3, '0');
      final a = ayahNumber.toString().padLeft(3, '0');
      return 'https://everyayah.com/data/$everyAyahFolder/$s$a.mp3';
    }
    final bitrate = islamicNetworkBitrate ?? '128';
    return 'https://cdn.islamic.network/quran/audio/$bitrate/$id/$globalAyahNumber.mp3';
  }

  String audioUrlForGlobalAyah(int globalAyahNumber) =>
      audioUrlFor(1, 1, globalAyahNumber);

  /// 16 verified Arabic reciters organized into 3 clear categories, each with
  /// continuous full-Surah MP3 streams (cdn.mp3quran.net) and single-Ayah URLs.
  static const List<QariVoice> available = [
    // --- Imams of the Two Holy Mosques (6) ---
    QariVoice(
      id: 'ar.abdurrahmaansudais',
      nameAr: 'عبدالرحمن السديس',
      nameEn: 'Abdurrahman As-Sudais',
      category: QariCategory.haramain,
      originAr: 'المسجد الحرام — مكة المكرمة',
      originEn: 'Masjid al-Haram, Makkah',
      surahAudioBaseUrl: 'https://cdn.mp3quran.net/audio/abdulrahman-sudais/r1/',
      islamicNetworkBitrate: '192',
    ),
    QariVoice(
      id: 'ar.saoodshuraym',
      nameAr: 'سعود الشريم',
      nameEn: 'Saud Ash-Shuraim',
      category: QariCategory.haramain,
      originAr: 'المسجد الحرام — مكة المكرمة',
      originEn: 'Masjid al-Haram, Makkah',
      surahAudioBaseUrl: 'https://cdn.mp3quran.net/audio/saud-shuraim/r1/',
      islamicNetworkBitrate: '64',
    ),
    QariVoice(
      id: 'ar.mahermuaiqly',
      nameAr: 'ماهر المعيقلي',
      nameEn: 'Maher Al-Muaiqly',
      category: QariCategory.haramain,
      originAr: 'المسجد الحرام — مكة المكرمة',
      originEn: 'Masjid al-Haram, Makkah',
      surahAudioBaseUrl: 'https://cdn.mp3quran.net/audio/maher-muaiqly/r1/',
      islamicNetworkBitrate: '128',
    ),
    QariVoice(
      id: 'ea.yasser',
      nameAr: 'ياسر الدوسري',
      nameEn: 'Yasser Ad-Dussary',
      category: QariCategory.haramain,
      originAr: 'المسجد الحرام — مكة المكرمة',
      originEn: 'Masjid al-Haram, Makkah',
      surahAudioBaseUrl: 'https://cdn.mp3quran.net/audio/yasser-dosari/r1/',
      everyAyahFolder: 'Yasser_Ad-Dussary_128kbps',
    ),
    QariVoice(
      id: 'ar.hudhaify',
      nameAr: 'علي بن عبدالرحمن الحذيفي',
      nameEn: 'Ali Al-Hudhaify',
      category: QariCategory.haramain,
      originAr: 'المسجد النبوي — المدينة المنورة',
      originEn: 'Al-Masjid an-Nabawi, Madinah',
      surahAudioBaseUrl: 'https://cdn.mp3quran.net/audio/ali-hudhaifi/r1/',
      islamicNetworkBitrate: '128',
    ),
    QariVoice(
      id: 'ar.muhammadayyoub',
      nameAr: 'محمد أيوب',
      nameEn: 'Muhammad Ayyoub',
      category: QariCategory.haramain,
      originAr: 'المسجد النبوي — المدينة المنورة',
      originEn: 'Al-Masjid an-Nabawi, Madinah',
      surahAudioBaseUrl: 'https://cdn.mp3quran.net/audio/muhammad-ayyub/r1/',
      islamicNetworkBitrate: '128',
    ),

    // --- Gulf & Arabian Peninsula (6) ---
    QariVoice(
      id: 'ar.alafasy',
      nameAr: 'مشاري راشد العفاسي',
      nameEn: 'Mishary Rashid Alafasy',
      category: QariCategory.gulf,
      originAr: 'الكويت',
      originEn: 'Kuwait',
      surahAudioBaseUrl: 'https://cdn.mp3quran.net/audio/mishary-alafasy/r1/',
      islamicNetworkBitrate: '128',
    ),
    QariVoice(
      id: 'ea.qatami',
      nameAr: 'ناصر القطامي',
      nameEn: 'Nasser Al-Qatami',
      category: QariCategory.gulf,
      originAr: 'الرياض — السعودية',
      originEn: 'Riyadh, Saudi Arabia',
      surahAudioBaseUrl: 'https://cdn.mp3quran.net/audio/nasser-qatami/r1/',
      everyAyahFolder: 'Nasser_Alqatami_128kbps',
    ),
    QariVoice(
      id: 'ea.ghamdi',
      nameAr: 'سعد الغامدي',
      nameEn: 'Saad Al-Ghamdi',
      category: QariCategory.gulf,
      originAr: 'الدمام — السعودية',
      originEn: 'Dammam, Saudi Arabia',
      surahAudioBaseUrl: 'https://cdn.mp3quran.net/audio/saad-ghamdi/r1/',
      everyAyahFolder: 'Ghamadi_40kbps',
    ),
    QariVoice(
      id: 'ar.ahmedajamy',
      nameAr: 'أحمد بن علي العجمي',
      nameEn: 'Ahmed Al-Ajamy',
      category: QariCategory.gulf,
      originAr: 'المنطقة الشرقية — السعودية',
      originEn: 'Eastern Province, Saudi Arabia',
      surahAudioBaseUrl: 'https://cdn.mp3quran.net/audio/ahmad-ajmi/r1/',
      islamicNetworkBitrate: '128',
    ),
    QariVoice(
      id: 'ar.shaatree',
      nameAr: 'أبو بكر الشاطري',
      nameEn: 'Abu Bakr Ash-Shatri',
      category: QariCategory.gulf,
      originAr: 'جدة — السعودية',
      originEn: 'Jeddah, Saudi Arabia',
      surahAudioBaseUrl: 'https://cdn.mp3quran.net/audio/abubakr-shatri/r1/',
      islamicNetworkBitrate: '128',
    ),
    QariVoice(
      id: 'ar.hanirifai',
      nameAr: 'هاني الرفاعي',
      nameEn: 'Hani Ar-Rifai',
      category: QariCategory.gulf,
      originAr: 'جدة — السعودية',
      originEn: 'Jeddah, Saudi Arabia',
      surahAudioBaseUrl: 'https://cdn.mp3quran.net/audio/hani-rifai/r1/',
      islamicNetworkBitrate: '192',
    ),

    // --- Classic Egyptian Masters (4) ---
    QariVoice(
      id: 'ar.husary',
      nameAr: 'محمود خليل الحصري',
      nameEn: 'Mahmoud Khalil Al-Husary',
      category: QariCategory.egypt,
      originAr: 'مصر — رواية حفص مرتّل',
      originEn: 'Egypt • Hafs Murattal',
      surahAudioBaseUrl: 'https://cdn.mp3quran.net/audio/mahmoud-husary/r1/',
      islamicNetworkBitrate: '128',
    ),
    QariVoice(
      id: 'ar.minshawi',
      nameAr: 'محمد صديق المنشاوي',
      nameEn: 'Muhammad Siddiq Al-Minshawi',
      category: QariCategory.egypt,
      originAr: 'مصر — تلاوة خاشعة',
      originEn: 'Egypt • Classic Murattal',
      surahAudioBaseUrl: 'https://cdn.mp3quran.net/audio/muhammad-minshawi/r1/',
      islamicNetworkBitrate: '128',
    ),
    QariVoice(
      id: 'ar.abdulsamad',
      nameAr: 'عبدالباسط عبدالصمد',
      nameEn: 'Abdul Basit Abdus Samad',
      category: QariCategory.egypt,
      originAr: 'مصر — ترتيل أصيل',
      originEn: 'Egypt • Timeless Murattal',
      surahAudioBaseUrl: 'https://cdn.mp3quran.net/audio/abdulbasit-abdulsamad/r3/',
      islamicNetworkBitrate: '64',
    ),
    QariVoice(
      id: 'ar.muhammadjibreel',
      nameAr: 'محمد جبريل',
      nameEn: 'Muhammad Jibreel',
      category: QariCategory.egypt,
      originAr: 'القاهرة — مصر',
      originEn: 'Cairo, Egypt',
      surahAudioBaseUrl: 'https://cdn.mp3quran.net/audio/muhammad-jibreel/r1/',
      islamicNetworkBitrate: '128',
    ),
  ];

  static QariVoice byId(String id) => available.firstWhere(
        (q) => q.id == id,
        orElse: () => byIdOrDefault,
      );

  static QariVoice get byIdOrDefault => available.firstWhere(
        (q) => q.id == defaultId,
        orElse: () => available.first,
      );

  static List<QariVoice> byCategory(QariCategory category) =>
      available.where((q) => q.category == category).toList(growable: false);
}

class DailyAyahRef {
  final int surah;
  final int ayah;

  const DailyAyahRef(this.surah, this.ayah);

  /// Curated serene & uplifting verses verified directly from `quran_uthmani.json.gz`.
  static const List<DailyAyahRef> curated = [
    DailyAyahRef(13, 28), // ألا بذكر الله تطمئن القلوب
    DailyAyahRef(2, 286),
    DailyAyahRef(94, 5),
    DailyAyahRef(94, 6),
    DailyAyahRef(2, 152),
    DailyAyahRef(2, 153),
    DailyAyahRef(2, 186),
    DailyAyahRef(3, 139),
    DailyAyahRef(3, 159),
    DailyAyahRef(3, 173),
    DailyAyahRef(9, 40),
    DailyAyahRef(9, 51),
    DailyAyahRef(14, 7),
    DailyAyahRef(16, 97),
    DailyAyahRef(20, 46),
    DailyAyahRef(24, 35),
    DailyAyahRef(29, 69),
    DailyAyahRef(33, 41),
    DailyAyahRef(39, 53),
    DailyAyahRef(40, 60),
    DailyAyahRef(48, 4),
    DailyAyahRef(50, 16),
    DailyAyahRef(55, 60),
    DailyAyahRef(57, 4),
    DailyAyahRef(59, 23),
    DailyAyahRef(65, 3),
    DailyAyahRef(67, 2),
    DailyAyahRef(73, 8),
    DailyAyahRef(93, 3),
    DailyAyahRef(93, 5),
  ];

  static DailyAyahRef forDate(DateTime date) {
    final dayOfYear = date.difference(DateTime(date.year, 1, 1)).inDays;
    return curated[dayOfYear % curated.length];
  }
}

class AyahSearchResult {
  final Surah surah;
  final Ayah ayah;

  const AyahSearchResult({required this.surah, required this.ayah});
}

class DailyAyahData {
  final Surah surah;
  final Ayah ayah;
  final String? translation;

  const DailyAyahData({
    required this.surah,
    required this.ayah,
    this.translation,
  });
}
