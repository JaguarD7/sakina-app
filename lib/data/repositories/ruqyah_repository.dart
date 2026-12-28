class RuqyahItem {
  final String id;
  final String titleAr;
  final String titleEn;
  final String arabicText;
  final String englishText;
  final String reference;
  final int targetCount;
  final bool isQuran;

  const RuqyahItem({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.arabicText,
    required this.englishText,
    required this.reference,
    this.targetCount = 1,
    this.isQuran = true,
  });
}

/// Verified Ruqyah from the Holy Quran and authentic Prophetic Sunnah.
class RuqyahRepository {
  RuqyahRepository._();

  static const List<RuqyahItem> quranic = [
    RuqyahItem(
      id: 'ruqyah_fatihah',
      titleAr: 'سورة الفاتحة',
      titleEn: 'Surah Al-Fatihah',
      arabicText:
          'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ ۝ ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَـٰلَمِينَ ۝ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ ۝ مَـٰلِكِ يَوْمِ ٱلدِّينِ ۝ إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ ۝ ٱهْدِنَا ٱلصِّرَٰطَ ٱلْمُسْتَقِيمَ ۝ صِرَٰطَ ٱلَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ ٱلْمَغْضُوبِ عَلَيْهِمْ وَلَا ٱلضَّآلِّينَ',
      englishText:
          'In the name of Allah, the Entirely Merciful, the Especially Merciful. All praise is due to Allah, Lord of the worlds...',
      reference: 'الفاتحة ١–٧ • صحيح البخاري',
      targetCount: 1,
      isQuran: true,
    ),
    RuqyahItem(
      id: 'ruqyah_kursi',
      titleAr: 'آية الكرسي',
      titleEn: 'Ayat al-Kursi',
      arabicText:
          'ٱللَّهُ لَآ إِلَـٰهَ إِلَّا هُوَ ٱلْحَىُّ ٱلْقَيُّومُ ۚ لَا تَأْخُذُهُۥ سِنَةٌ وَلَا نَوْمٌ ۚ لَّهُۥ مَا فِى ٱلسَّمَـٰوَٰتِ وَمَا فِى ٱلْأَرْضِ ۗ مَن ذَا ٱلَّذِى يَشْفَعُ عِندَهُۥٓ إِلَّا بِإِذْنِهِۦ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَىْءٍ مِّنْ عِلْمِهِۦٓ إِلَّا بِمَا شَآءَ ۚ وَسِعَ كُرْسِيُّهُ ٱلسَّمَـٰوَٰتِ وَٱلْأَرْضَ ۖ وَلَا يَـُٔودُهُۥ حِفْظُهُمَا ۚ وَهُوَ ٱلْعَلِىُّ ٱلْعَظِيمُ',
      englishText:
          'Allah - there is no deity except Him, the Ever-Living, the Sustainer of all existence...',
      reference: 'البقرة ٢٥٥ • صحيح البخاري',
      targetCount: 1,
      isQuran: true,
    ),
    RuqyahItem(
      id: 'ruqyah_baqarah_end',
      titleAr: 'خواتيم سورة البقرة',
      titleEn: 'Last 2 Ayahs of Al-Baqarah',
      arabicText:
          'ءَامَنَ ٱلرَّسُولُ بِمَآ أُنزِلَ إِلَيْهِ مِن رَّبِّهِۦ وَٱلْمُؤْمِنُونَ ۚ كُلٌّ ءَامَنَ بِٱللَّهِ وَمَلَـٰٓئِكَتِهِۦ وَكُتُبِهِۦ وَرُسُلِهِۦ لَا نُفَرِّقُ بَيْنَ أَحَدٍ مِّن رُّسُلِهِۦ ۚ وَقَالُوا۟ سَمِعْنَا وَأَطَعْنَا ۖ غُفْرَانَكَ رَبَّنَا وَإِلَيْكَ ٱلْمَصِيرُ ۝ لَا يُكَلِّفُ ٱللَّهُ نَفْسًا إِلَّا وُسْعَهَا ۚ لَهَا مَا كَسَبَتْ وَعَلَيْهَا مَا ٱكْتَسَبَتْ ۗ رَبَّنَا لَا تُؤَاخِذْنَآ إِن نَّسِينَآ أَوْ أَخْطَأْنَا ۚ رَبَّنَا وَلَا تَحْمِلْ عَلَيْنَآ إِصْرًا كَمَا حَمَلْتَهُۥ عَلَى ٱلَّذِينَ مِن قَبْلِنَا ۚ رَبَّنَا وَلَا تُحَمِّلْنَا مَا لَا طَاقَةَ لَنَا بِهِۦ ۖ وَٱعْفُ عَنَّا وَٱغْفِرْ لَنَا وَٱرْحَمْنَآ ۚ أَنتَ مَوْلَىٰنَا فَٱنصُرْنَا عَلَى ٱلْقَوْمِ ٱلْكَـٰفِرِينَ',
      englishText:
          'The Messenger has believed in what was revealed to him from his Lord, and so have the believers...',
      reference: 'البقرة ٢٨٥–٢٨٦ • متفق عليه',
      targetCount: 1,
      isQuran: true,
    ),
    RuqyahItem(
      id: 'ruqyah_ikhlas',
      titleAr: 'سورة الإخلاص',
      titleEn: 'Surah Al-Ikhlas',
      arabicText:
          'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ ۝ قُلْ هُوَ ٱللَّهُ أَحَدٌ ۝ ٱللَّهُ ٱلصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُن لَّهُۥ كُفُوًا أَحَدٌۢ',
      englishText:
          'Say, He is Allah, the One. Allah, the Eternal Refuge...',
      reference: 'الإخلاص ١–٤ • ٣ مرات',
      targetCount: 3,
      isQuran: true,
    ),
    RuqyahItem(
      id: 'ruqyah_falaq',
      titleAr: 'سورة الفلق',
      titleEn: 'Surah Al-Falaq',
      arabicText:
          'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ ۝ قُلْ أَعُوذُ بِرَبِّ ٱلْفَلَقِ ۝ مِن شَرِّ مَا خَلَقَ ۝ وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ ۝ وَمِن شَرِّ ٱلنَّفَّـٰثَـٰتِ فِى ٱلْعُقَدِ ۝ وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ',
      englishText:
          'Say, I seek refuge in the Lord of daybreak from the evil of that which He created...',
      reference: 'الفلق ١–٥ • ٣ مرات',
      targetCount: 3,
      isQuran: true,
    ),
    RuqyahItem(
      id: 'ruqyah_nas',
      titleAr: 'سورة الناس',
      titleEn: 'Surah An-Nas',
      arabicText:
          'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ ۝ قُلْ أَعُوذُ بِرَبِّ ٱلنَّاسِ ۝ مَلِكِ ٱلنَّاسِ ۝ إِلَـٰهِ ٱلنَّاسِ ۝ مِن شَرِّ ٱلْوَسْوَاسِ ٱلْخَنَّاسِ ۝ ٱلَّذِى يُوَسْوِسُ فِى صُدُورِ ٱلنَّاسِ ۝ مِنَ ٱلْجِنَّةِ وَٱلنَّاسِ',
      englishText:
          'Say, I seek refuge in the Lord of mankind, the Sovereign of mankind...',
      reference: 'الناس ١–٦ • ٣ مرات',
      targetCount: 3,
      isQuran: true,
    ),
  ];

  static const List<RuqyahItem> prophetic = [
    RuqyahItem(
      id: 'ruqyah_sunnah_1',
      titleAr: 'رقية جبريل عليه السلام',
      titleEn: 'Ruqyah of Jibreel',
      arabicText:
          'بِسْمِ اللَّهِ أَرْقِيكَ، مِنْ كُلِّ شَيْءٍ يُؤْذِيكَ، مِنْ شَرِّ كُلِّ نَفْسٍ أَوْ عَيْنِ حَاسِدٍ اللَّهُ يَشْفِيكَ، بِسْمِ اللَّهِ أَرْقِيكَ',
      englishText:
          'In the name of Allah I perform ruqyah for you from everything that harms you, from the evil of every soul or envious eye. May Allah heal you.',
      reference: 'صحيح مسلم ٢١٨٦ • ٣ مرات',
      targetCount: 3,
      isQuran: false,
    ),
    RuqyahItem(
      id: 'ruqyah_sunnah_2',
      titleAr: 'دعاء الشفاء التام',
      titleEn: 'Supplication for Complete Healing',
      arabicText:
          'اللَّهُمَّ رَبَّ النَّاسِ أَذْهِبِ الْبَاسَ، اشْفِهِ وَأَنْتَ الشَّافِي، لَا شِفَاءَ إِلَّا شِفَاؤُكَ، شِفَاءً لَا يُغَادِرُ سَقَمًا',
      englishText:
          'O Allah, Lord of mankind, remove the harm. Heal him, for You are the Healer; there is no healing except Your healing, a healing that leaves no illness.',
      reference: 'صحيح البخاري ٥٧٤٣ • ٣ مرات',
      targetCount: 3,
      isQuran: false,
    ),
    RuqyahItem(
      id: 'ruqyah_sunnah_3',
      titleAr: 'الاستعاذة بكلمات الله التامات',
      titleEn: 'Seeking Refuge in Allah\'s Perfect Words',
      arabicText:
          'أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ',
      englishText:
          'I seek refuge in the perfect words of Allah from the evil of what He has created.',
      reference: 'صحيح مسلم ٢٧٠٨ • ٣ مرات',
      targetCount: 3,
      isQuran: false,
    ),
    RuqyahItem(
      id: 'ruqyah_sunnah_4',
      titleAr: 'دعاء عند موضع الألم',
      titleEn: 'Dua for Pain in the Body',
      arabicText:
          'بِسْمِ اللَّهِ (ثلاثاً)، أَعُوذُ بِاللَّهِ وَقُدْرَتِهِ مِنْ شَرِّ مَا أَجِدُ وَأُحَاذِرُ',
      englishText:
          'Bismillah (3x). I seek refuge in Allah and His power from the evil of what I feel and fear.',
      reference: 'صحيح مسلم ٢٢٠٢ • ٧ مرات',
      targetCount: 7,
      isQuran: false,
    ),
    RuqyahItem(
      id: 'ruqyah_sunnah_5',
      titleAr: 'سؤال الله الشفاء سبع مرات',
      titleEn: 'Seven-fold Healing Supplication',
      arabicText:
          'أَسْأَلُ اللَّهَ الْعَظِيمَ رَبَّ الْعَرْشِ الْعَظِيمِ أَنْ يَشْفِيَكَ',
      englishText:
          'I ask Allah the Almighty, Lord of the Mighty Throne, to heal you.',
      reference: 'سنن أبي داود • صحيح • ٧ مرات',
      targetCount: 7,
      isQuran: false,
    ),
    RuqyahItem(
      id: 'ruqyah_sunnah_6',
      titleAr: 'الحفظ من كل ضرر',
      titleEn: 'Protection from Every Harm',
      arabicText:
          'بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ',
      englishText:
          'In the name of Allah, with whose name nothing on earth or in heaven can cause harm, and He is the All-Hearing, All-Knowing.',
      reference: 'سنن أبي داود والترمذي • ٣ مرات',
      targetCount: 3,
      isQuran: false,
    ),
  ];

  static List<RuqyahItem> get all => [...quranic, ...prophetic];
}
