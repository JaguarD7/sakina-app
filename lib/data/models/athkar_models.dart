class DhikrCategory {
  final String id;
  final String titleAr;
  final String titleEn;
  final String subtitleAr;
  final String subtitleEn;
  final String iconKey;

  const DhikrCategory({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.subtitleAr,
    required this.subtitleEn,
    required this.iconKey,
  });

  String title({required bool isArabic}) => isArabic ? titleAr : titleEn;
  String subtitle({required bool isArabic}) => isArabic ? subtitleAr : subtitleEn;
}

class DhikrItem {
  final String id;
  final String categoryId;
  final String arabicText;
  final String englishText;
  final String reference;
  final String virtueAr;
  final String virtueEn;
  final int targetCount;

  const DhikrItem({
    required this.id,
    required this.categoryId,
    required this.arabicText,
    required this.englishText,
    required this.reference,
    this.virtueAr = '',
    this.virtueEn = '',
    this.targetCount = 1,
  });

  String virtue({required bool isArabic}) => isArabic ? virtueAr : virtueEn;
}

class TasbihPreset {
  final String id;
  final String phraseAr;
  final String phraseEn;
  final int defaultTarget;
  final String reference;

  const TasbihPreset({
    required this.id,
    required this.phraseAr,
    required this.phraseEn,
    required this.defaultTarget,
    required this.reference,
  });

  static const List<TasbihPreset> presets = [
    TasbihPreset(
      id: 'subhanallah',
      phraseAr: 'سُبْحَانَ اللَّهِ',
      phraseEn: 'SubhanAllah (Glory be to Allah)',
      defaultTarget: 33,
      reference: 'رواه مسلم',
    ),
    TasbihPreset(
      id: 'alhamdulillah',
      phraseAr: 'الْحَمْدُ لِلَّهِ',
      phraseEn: 'Alhamdulillah (Praise be to Allah)',
      defaultTarget: 33,
      reference: 'رواه مسلم',
    ),
    TasbihPreset(
      id: 'allahuakbar',
      phraseAr: 'اللَّهُ أَكْبَرُ',
      phraseEn: 'Allahu Akbar (Allah is the Greatest)',
      defaultTarget: 33,
      reference: 'رواه مسلم',
    ),
    TasbihPreset(
      id: 'istighfar',
      phraseAr: 'أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ',
      phraseEn: 'Astaghfirullah wa atubu ilayh',
      defaultTarget: 100,
      reference: 'رواه البخاري ومسلم',
    ),
    TasbihPreset(
      id: 'hawqala',
      phraseAr: 'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
      phraseEn: 'La hawla wa la quwwata illa billah',
      defaultTarget: 33,
      reference: 'متفق عليه',
    ),
    TasbihPreset(
      id: 'tahlil',
      phraseAr: 'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ',
      phraseEn: 'La ilaha illallah wahdahu la sharika lah',
      defaultTarget: 100,
      reference: 'متفق عليه',
    ),
    TasbihPreset(
      id: 'subhanallah_wabihamdih',
      phraseAr: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
      phraseEn: 'SubhanAllahi wa bihamdihi',
      defaultTarget: 100,
      reference: 'متفق عليه',
    ),
    TasbihPreset(
      id: 'salawat',
      phraseAr: 'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
      phraseEn: 'O Allah, send peace & blessings upon Muhammad',
      defaultTarget: 100,
      reference: 'رواه مسلم',
    ),
  ];
}
