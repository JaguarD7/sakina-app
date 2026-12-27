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

enum MuezzinCategory { haramain, gulf, egyptAndAqsa, fajr }

extension MuezzinCategoryX on MuezzinCategory {
  String label({required bool isArabic}) {
    switch (this) {
      case MuezzinCategory.haramain:
        return isArabic ? 'أذان الحرمين الشريفين' : 'Haramain (Makkah & Madinah)';
      case MuezzinCategory.gulf:
        return isArabic ? 'مؤذّنو الخليج والجزيرة' : 'Gulf & Saudi Muezzins';
      case MuezzinCategory.egyptAndAqsa:
        return isArabic
            ? 'المدرسة المصرية والأقصى'
            : 'Egypt & Al-Aqsa Heritage';
      case MuezzinCategory.fajr:
        return isArabic
            ? 'أذان الفجر (الصلاة خير من النوم)'
            : 'Fajr Adhan (Special)';
    }
  }

  String shortLabel({required bool isArabic}) {
    switch (this) {
      case MuezzinCategory.haramain:
        return isArabic ? 'الحرمين' : 'Haramain';
      case MuezzinCategory.gulf:
        return isArabic ? 'الخليج والجزيرة' : 'Gulf & KSA';
      case MuezzinCategory.egyptAndAqsa:
        return isArabic ? 'مصر والأقصى' : 'Egypt & Aqsa';
      case MuezzinCategory.fajr:
        return isArabic ? 'أذان الفجر' : 'Fajr';
    }
  }

  String subtitle({required bool isArabic}) {
    switch (this) {
      case MuezzinCategory.haramain:
        return isArabic
            ? 'المسجد الحرام والمسجد النبوي الشريف'
            : 'Masjid al-Haram & Al-Masjid an-Nabawi';
      case MuezzinCategory.gulf:
        return isArabic
            ? 'أصوات عذبة من السعودية والكويت'
            : 'Beloved voices from Saudi Arabia & Kuwait';
      case MuezzinCategory.egyptAndAqsa:
        return isArabic
            ? 'تراث مصر الخالد والمسجد الأقصى المبارك'
            : 'Classic Egyptian masters & Jerusalem';
      case MuezzinCategory.fajr:
        return isArabic
            ? 'تسجيلات خاصة تتضمن التثويب في صلاة الفجر'
            : 'Dedicated Fajr recordings with As-Salatu Khayrun Minan-Nawm';
    }
  }
}

class MuezzinVoice {
  final String id;
  final String nameAr;
  final String nameEn;
  final String locationAr;
  final String locationEn;
  final MuezzinCategory category;
  final String audioUrl;
  final bool isFajrSpecial;

  const MuezzinVoice({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.locationAr,
    required this.locationEn,
    required this.category,
    required this.audioUrl,
    this.isFajrSpecial = false,
  });

  String get androidRawResource => 'adhan_$id';
  String get iosSoundFile => 'adhan_$id.caf';

  String label({required bool isArabic}) => isArabic ? nameAr : nameEn;
  String location({required bool isArabic}) => isArabic ? locationAr : locationEn;

  static const String takbeerRawResource = 'adhan_takbeer';
  static const String takbeerIosSoundFile = 'adhan_takbeer.caf';
  static const String defaultMainId = 'makkah_ali_mulla';
  static const String defaultFajrId = 'fajr_makkah';

  static const String _baseUrl =
      'https://raw.githubusercontent.com/Kiwifu/adhan-mp3/main/';

  /// 20 verified authentic Muezzin voices organized across 4 categories.
  static const List<MuezzinVoice> available = [
    // --- Haramain (Makkah & Madinah) ---
    MuezzinVoice(
      id: 'makkah_ali_mulla',
      nameAr: 'الشيخ علي بن أحمد ملا',
      nameEn: 'Sheikh Ali Ahmad Mulla',
      locationAr: 'المسجد الحرام — مكة المكرمة',
      locationEn: 'Masjid al-Haram, Makkah',
      category: MuezzinCategory.haramain,
      audioUrl: '${_baseUrl}Ali_Ibn_Ahmad_Mala_HQ.mp3',
    ),
    MuezzinVoice(
      id: 'madinah_haram',
      nameAr: 'أذان المسجد النبوي الشريف',
      nameEn: 'Al-Masjid an-Nabawi Adhan',
      locationAr: 'المسجد النبوي — المدينة المنورة',
      locationEn: 'Al-Masjid an-Nabawi, Madinah',
      category: MuezzinCategory.haramain,
      audioUrl:
          '${_baseUrl}Adhan_Al_Haram_Al_Madani_-_Al_Madinah_1_%28%D8%A3%D8%B0%D8%A7%D9%86_%D8%A7%D9%84%D8%AD%D8%B1%D9%85_%D8%A7%D9%84%D9%85%D8%AF%D9%86%D9%8A_-_%D8%A7%D9%84%D9%85%D8%AF%D9%8A%D9%86%D8%A9_%D8%A7%D9%84%D9%85%D9%86%D9%88%D8%B1%D8%A9%29.mp3',
    ),
    MuezzinVoice(
      id: 'madinah_suraihi',
      nameAr: 'الشيخ عبدالمجيد السريحي',
      nameEn: 'Sheikh Abdulmajid Al-Suraihi',
      locationAr: 'المسجد النبوي — المدينة المنورة',
      locationEn: 'Al-Masjid an-Nabawi, Madinah',
      category: MuezzinCategory.haramain,
      audioUrl:
          '${_baseUrl}Abdul_Majid_Al_Surehi_1_%28%D8%B9%D8%A8%D8%AF%D8%A7%D9%84%D9%85%D8%AC%D9%8A%D8%AF_%D8%A7%D9%84%D8%B3%D8%B1%D9%8A%D8%AD%D9%8A%29.mp3',
    ),
    MuezzinVoice(
      id: 'makkah_hadrawi',
      nameAr: 'الشيخ فاروق عبدالرحمن حضراوي',
      nameEn: 'Sheikh Farooq Hadrawi',
      locationAr: 'المسجد الحرام — مكة المكرمة',
      locationEn: 'Masjid al-Haram, Makkah',
      category: MuezzinCategory.haramain,
      audioUrl:
          '${_baseUrl}Faruq_Abdul_Rahman_Hadrawe_-_Al_Haram_Al_Maki_%28%D9%81%D8%A7%D8%B1%D9%88%D9%82_%D8%B9%D8%A8%D8%AF%D8%A7%D9%84%D8%B1%D8%AD%D9%85%D9%86_%D8%AD%D8%B6%D8%B1%D8%A7%D9%88%D9%8A_-_%D8%A7%D9%84%D8%AD%D8%B1%D9%85_%D8%A7%D9%84%D9%85%D9%83%D9%8A%29.mp3',
    ),
    MuezzinVoice(
      id: 'makkah_raml',
      nameAr: 'الشيخ محمد خليل رمل',
      nameEn: 'Sheikh Muhammad Khalil Raml',
      locationAr: 'المسجد الحرام — مكة المكرمة',
      locationEn: 'Masjid al-Haram, Makkah',
      category: MuezzinCategory.haramain,
      audioUrl:
          '${_baseUrl}Muhammad_Khaleel_Raml_-_Al_Haram_Al_Maki_%28%D9%85%D8%AD%D9%85%D8%AF_%D8%AE%D9%84%D9%8A%D9%84_%D8%B1%D9%85%D9%84_-_%D8%A7%D9%84%D8%AD%D8%B1%D9%85_%D8%A7%D9%84%D9%85%D9%83%D9%8A%29.mp3',
    ),

    // --- Gulf & Saudi Muezzins ---
    MuezzinVoice(
      id: 'mishary_alafasy',
      nameAr: 'مشاري راشد العفاسي',
      nameEn: 'Mishary Rashid Alafasy',
      locationAr: 'الكويت',
      locationEn: 'Kuwait',
      category: MuezzinCategory.gulf,
      audioUrl:
          '${_baseUrl}Mishary_Al_Afasy_-_HQ_%28%D9%85%D8%B4%D8%A7%D8%B1%D9%8A_%D8%A7%D9%84%D8%B9%D9%81%D8%A7%D8%B3%D9%8A%29.mp3',
    ),
    MuezzinVoice(
      id: 'nasser_qatami',
      nameAr: 'ناصر القطامي',
      nameEn: 'Nasser Al-Qatami',
      locationAr: 'الرياض — السعودية',
      locationEn: 'Riyadh, Saudi Arabia',
      category: MuezzinCategory.gulf,
      audioUrl:
          '${_baseUrl}Nasser_Al_Qatami_-_HQ_%28%D9%86%D8%A7%D8%B5%D8%B1_%D8%A7%D9%84%D9%82%D8%B7%D8%A7%D9%85%D9%8A%29.mp3',
    ),
    MuezzinVoice(
      id: 'yasser_dosari',
      nameAr: 'ياسر الدوسري',
      nameEn: 'Yasser Al-Dosari',
      locationAr: 'المملكة العربية السعودية',
      locationEn: 'Saudi Arabia',
      category: MuezzinCategory.gulf,
      audioUrl:
          '${_baseUrl}Yasser_Al-Dosari_-_Saudi_Arabia_%28%D9%8A%D8%A7%D8%B3%D8%B1_%D8%A7%D9%84%D8%AF%D9%88%D8%B3%D8%B1%D9%8A_-_%D8%A7%D9%84%D9%85%D9%85%D9%84%D9%83%D8%A9_%D8%A7%D9%84%D8%B9%D8%B1%D8%A8%D9%8A%D8%A9_%D8%A7%D9%84%D8%B3%D8%B9%D9%88%D8%AF%D9%8A%D8%A9%29.mp3',
    ),
    MuezzinVoice(
      id: 'mansur_zahrani',
      nameAr: 'منصور الزهراني',
      nameEn: 'Mansur Al-Zahrani',
      locationAr: 'المملكة العربية السعودية',
      locationEn: 'Saudi Arabia',
      category: MuezzinCategory.gulf,
      audioUrl:
          '${_baseUrl}Mansur_Al_Zahrane_-_HQ_%28%D9%85%D9%86%D8%B5%D9%88%D8%B1_%D8%A7%D9%84%D8%B2%D9%87%D8%B1%D8%A7%D9%86%D9%8A%29.mp3',
    ),
    MuezzinVoice(
      id: 'hamad_daghriri',
      nameAr: 'حمد الدغريري',
      nameEn: 'Hamad Al-Daghriri',
      locationAr: 'المملكة العربية السعودية',
      locationEn: 'Saudi Arabia',
      category: MuezzinCategory.gulf,
      audioUrl:
          '${_baseUrl}Hamad_Al_Daghriri_-_HQ_%28%D8%AD%D9%85%D8%AF_%D8%A7%D9%84%D8%AF%D8%BA%D8%B1%D9%8A%D8%B1%D9%8A%29.mp3',
    ),
    MuezzinVoice(
      id: 'masjid_rajhi',
      nameAr: 'أذان جامع الراجحي',
      nameEn: 'Al-Rajhi Grand Mosque',
      locationAr: 'الرياض — السعودية',
      locationEn: 'Riyadh, Saudi Arabia',
      category: MuezzinCategory.gulf,
      audioUrl:
          '${_baseUrl}Adhan_Masjid_Al_Rajehe_Saudi_Arabia_1_%28%D8%A3%D8%B0%D8%A7%D9%86_%D9%85%D8%B3%D8%AC%D8%AF_%D8%A7%D9%84%D8%B1%D8%A7%D8%AC%D8%AD%D9%8A_%D8%A7%D9%84%D8%B3%D8%B9%D9%88%D8%AF%D9%8A%D8%A9%29.mp3',
    ),

    // --- Egypt & Al-Aqsa Heritage ---
    MuezzinVoice(
      id: 'abdulbasit',
      nameAr: 'عبدالباسط عبدالصمد',
      nameEn: 'Abdul Basit Abdus Samad',
      locationAr: 'مصر',
      locationEn: 'Egypt',
      category: MuezzinCategory.egyptAndAqsa,
      audioUrl:
          '${_baseUrl}Abdulbasit_Abdusamad_1_-_Egypt_%28%D8%B9%D8%A8%D8%AF_%D8%A7%D9%84%D8%A8%D8%A7%D8%B3%D8%B7_%D8%B9%D8%A8%D8%AF_%D8%A7%D9%84%D8%B5%D9%85%D8%AF_-_%D9%85%D8%B5%D8%B1%29.mp3',
    ),
    MuezzinVoice(
      id: 'husary',
      nameAr: 'محمود خليل الحصري',
      nameEn: 'Mahmoud Khalil Al-Husary',
      locationAr: 'القاهرة — مصر',
      locationEn: 'Cairo, Egypt',
      category: MuezzinCategory.egyptAndAqsa,
      audioUrl:
          '${_baseUrl}Mahmoud_Khalil_Al_Hussary_-_Cairo_%28%D9%85%D8%AD%D9%85%D9%88%D8%AF_%D8%AE%D9%84%D9%8A%D9%84_%D8%A7%D9%84%D8%AD%D8%B5%D8%B1%D9%8A_-_%D8%A7%D9%84%D9%82%D8%A7%D9%87%D8%B1%D8%A9%29.mp3',
    ),
    MuezzinVoice(
      id: 'minshawi',
      nameAr: 'محمد صديق المنشاوي',
      nameEn: 'Muhammad Siddiq Al-Minshawi',
      locationAr: 'مصر',
      locationEn: 'Egypt',
      category: MuezzinCategory.egyptAndAqsa,
      audioUrl:
          '${_baseUrl}Mohamed_Siddiq_El-Minshawi_-_Egypt_1_%28%D9%85%D8%AD%D9%85%D8%AF_%D8%B5%D8%AF%D9%8A%D9%82_%D8%A7%D9%84%D9%85%D9%86%D8%B4%D8%A7%D9%88%D9%8A_-_%D9%85%D8%B5%D8%B1%29.mp3',
    ),
    MuezzinVoice(
      id: 'muhammad_refaat',
      nameAr: 'الشيخ محمد رفعت',
      nameEn: 'Sheikh Muhammad Rifaat',
      locationAr: 'القاهرة — مصر',
      locationEn: 'Cairo, Egypt',
      category: MuezzinCategory.egyptAndAqsa,
      audioUrl:
          '${_baseUrl}Muhammad_Refaat_-_Cairo_%28%D9%85%D8%AD%D9%85%D8%AF_%D8%B1%D9%81%D8%B9%D8%AA_-_%D8%A7%D9%84%D9%82%D8%A7%D9%87%D8%B1%D8%A9%29.mp3',
    ),
    MuezzinVoice(
      id: 'naqshbandi',
      nameAr: 'الشيخ سيد النقشبندي',
      nameEn: 'Sheikh Sayed Al-Naqshbandi',
      locationAr: 'مصر',
      locationEn: 'Egypt',
      category: MuezzinCategory.egyptAndAqsa,
      audioUrl:
          '${_baseUrl}Sheikh_Al_Naqshbandi_%28%D8%A7%D9%84%D8%B4%D9%8A%D8%AE_%D8%A7%D9%84%D9%86%D9%82%D8%B4%D8%A8%D9%86%D8%AF%D9%89%29.mp3',
    ),
    MuezzinVoice(
      id: 'al_aqsa',
      nameAr: 'أذان المسجد الأقصى المبارك',
      nameEn: 'Al-Aqsa Mosque Adhan',
      locationAr: 'القدس الشريف — فلسطين',
      locationEn: 'Jerusalem, Palestine',
      category: MuezzinCategory.egyptAndAqsa,
      audioUrl:
          '${_baseUrl}Adhan_Al_Aqsa_-_Jerusalem_%28%D8%A3%D8%B0%D8%A7%D9%86_%D8%A7%D9%84%D9%85%D8%B3%D8%AC%D8%AF_%D8%A7%D9%84%D8%A3%D9%82%D8%B5%D9%89_-_%D8%A7%D9%84%D9%82%D8%AF%D8%B3%29.mp3',
    ),

    // --- Fajr Adhan (Special) ---
    MuezzinVoice(
      id: 'fajr_makkah',
      nameAr: 'أذان الفجر — المسجد الحرام',
      nameEn: 'Fajr Adhan — Makkah',
      locationAr: 'المسجد الحرام — مكة المكرمة',
      locationEn: 'Masjid al-Haram, Makkah',
      category: MuezzinCategory.fajr,
      audioUrl:
          '${_baseUrl}Adhan_Fajr_Al_Haram_Al_Maki_%28%D8%A3%D8%B0%D8%A7%D9%86_%D8%A7%D9%84%D9%81%D8%AC%D8%B1_%D8%A7%D9%84%D8%AD%D8%B1%D9%85_%D8%A7%D9%84%D9%85%D9%83%D9%8A%29.mp3',
      isFajrSpecial: true,
    ),
    MuezzinVoice(
      id: 'fajr_madinah',
      nameAr: 'أذان الفجر — المسجد النبوي',
      nameEn: 'Fajr Adhan — Madinah',
      locationAr: 'المسجد النبوي — المدينة المنورة',
      locationEn: 'Al-Masjid an-Nabawi, Madinah',
      category: MuezzinCategory.fajr,
      audioUrl:
          '${_baseUrl}Adhan_Fajr_Al_Haram_Al_Madani_%28%D8%A3%D8%B0%D8%A7%D9%86_%D8%A7%D9%84%D9%81%D8%AC%D8%B1_%D8%A7%D9%84%D8%AD%D8%B1%D9%85_%D8%A7%D9%84%D9%85%D8%AF%D9%86%D9%8A%29.mp3',
      isFajrSpecial: true,
    ),
    MuezzinVoice(
      id: 'fajr_alafasy',
      nameAr: 'أذان الفجر — مشاري العفاسي',
      nameEn: 'Fajr Adhan — Alafasy',
      locationAr: 'الكويت',
      locationEn: 'Kuwait',
      category: MuezzinCategory.fajr,
      audioUrl:
          '${_baseUrl}Mishary_Rashid_Alafasy_3_-_Fajr_Kuwait_%28%D9%85%D8%B4%D8%A7%D8%B1%D9%8A_%D8%B1%D8%A7%D8%B4%D8%AF_%D8%A7%D9%84%D8%B9%D9%81%D8%A7%D8%B3%D9%8A_-_%D9%81%D8%AC%D8%B1_%D8%A7%D9%84%D9%83%D9%88%D9%8A%D8%AA%29.mp3',
      isFajrSpecial: true,
    ),
  ];

  static MuezzinVoice byId(String id) => available.firstWhere(
        (m) => m.id == id,
        orElse: () => available.first,
      );

  static List<MuezzinVoice> byCategory(MuezzinCategory category) =>
      available.where((m) => m.category == category).toList(growable: false);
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
      nameAr: 'الخبر',
      nameEn: 'Khobar',
      countryAr: 'السعودية',
      countryEn: 'Saudi Arabia',
      latitude: 26.2172,
      longitude: 50.1971,
    ),
    CityOption(
      nameAr: 'الطائف',
      nameEn: 'Taif',
      countryAr: 'السعودية',
      countryEn: 'Saudi Arabia',
      latitude: 21.2854,
      longitude: 40.4262,
    ),
    CityOption(
      nameAr: 'أبها',
      nameEn: 'Abha',
      countryAr: 'السعودية',
      countryEn: 'Saudi Arabia',
      latitude: 18.2164,
      longitude: 42.5053,
    ),
    CityOption(
      nameAr: 'خميس مشيط',
      nameEn: 'Khamis Mushait',
      countryAr: 'السعودية',
      countryEn: 'Saudi Arabia',
      latitude: 18.3000,
      longitude: 42.7333,
    ),
    CityOption(
      nameAr: 'تبوك',
      nameEn: 'Tabuk',
      countryAr: 'السعودية',
      countryEn: 'Saudi Arabia',
      latitude: 28.3835,
      longitude: 36.5662,
    ),
    CityOption(
      nameAr: 'بريدة',
      nameEn: 'Buraidah',
      countryAr: 'السعودية',
      countryEn: 'Saudi Arabia',
      latitude: 26.3260,
      longitude: 43.9750,
    ),
    CityOption(
      nameAr: 'حائل',
      nameEn: 'Hail',
      countryAr: 'السعودية',
      countryEn: 'Saudi Arabia',
      latitude: 27.5114,
      longitude: 41.7208,
    ),
    CityOption(
      nameAr: 'الأحساء (الهفوف)',
      nameEn: 'Al-Ahsa (Hofuf)',
      countryAr: 'السعودية',
      countryEn: 'Saudi Arabia',
      latitude: 25.3833,
      longitude: 49.5833,
    ),
    CityOption(
      nameAr: 'نجران',
      nameEn: 'Najran',
      countryAr: 'السعودية',
      countryEn: 'Saudi Arabia',
      latitude: 17.4933,
      longitude: 44.1277,
    ),
    CityOption(
      nameAr: 'جازان',
      nameEn: 'Jazan',
      countryAr: 'السعودية',
      countryEn: 'Saudi Arabia',
      latitude: 16.8892,
      longitude: 42.5511,
    ),
    CityOption(
      nameAr: 'ينبع',
      nameEn: 'Yanbu',
      countryAr: 'السعودية',
      countryEn: 'Saudi Arabia',
      latitude: 24.0895,
      longitude: 38.0618,
    ),
    CityOption(
      nameAr: 'الجبيل',
      nameEn: 'Jubail',
      countryAr: 'السعودية',
      countryEn: 'Saudi Arabia',
      latitude: 27.0046,
      longitude: 49.6225,
    ),
    CityOption(
      nameAr: 'الباحة',
      nameEn: 'Al-Baha',
      countryAr: 'السعودية',
      countryEn: 'Saudi Arabia',
      latitude: 20.0129,
      longitude: 41.4677,
    ),
    CityOption(
      nameAr: 'سكاكا',
      nameEn: 'Sakaka',
      countryAr: 'السعودية',
      countryEn: 'Saudi Arabia',
      latitude: 29.9697,
      longitude: 40.2064,
    ),
    CityOption(
      nameAr: 'عرعر',
      nameEn: 'Arar',
      countryAr: 'السعودية',
      countryEn: 'Saudi Arabia',
      latitude: 30.9753,
      longitude: 41.0381,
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
