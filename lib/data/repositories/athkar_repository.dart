import '../models/athkar_models.dart';

/// Verified collection of Athkar & Duas sourced exclusively from
/// Hisn al-Muslim (حصن المسلم), the Holy Quran, Sahih Al-Bukhari, and Sahih Muslim.
class AthkarRepository {
  AthkarRepository._();

  static const List<DhikrCategory> categories = [
    DhikrCategory(
      id: 'morning',
      titleAr: 'أذكار الصباح',
      titleEn: 'Morning Athkar',
      subtitleAr: 'حصن المسلم • تحفظك وتبارك يومك',
      subtitleEn: 'Hisn al-Muslim • Protection & blessings',
      iconKey: 'morning',
    ),
    DhikrCategory(
      id: 'evening',
      titleAr: 'أذكار المساء',
      titleEn: 'Evening Athkar',
      subtitleAr: 'حصن المسلم • سكينة وأمان حتى الصباح',
      subtitleEn: 'Hisn al-Muslim • Serenity until dawn',
      iconKey: 'evening',
    ),
    DhikrCategory(
      id: 'after_prayer',
      titleAr: 'أذكار بعد الصلاة',
      titleEn: 'After-Prayer Athkar',
      subtitleAr: 'السنن الواردة عقب الصلوات المفروضة',
      subtitleEn: 'Sunnah remembrances after Salah',
      iconKey: 'prayer',
    ),
    DhikrCategory(
      id: 'sleep_wake',
      titleAr: 'أذكار النوم والاستيقاظ',
      titleEn: 'Sleep & Wake Athkar',
      subtitleAr: 'آداب وأذكار السكون وبداية اليوم',
      subtitleEn: 'Peaceful sleep and waking up in gratitude',
      iconKey: 'sleep',
    ),
    DhikrCategory(
      id: 'quran_duas',
      titleAr: 'أدعية قرآنية',
      titleEn: 'Quranic Duas',
      subtitleAr: 'مختارات من دعاء الأنبياء والصالحين في القرآن',
      subtitleEn: 'Supplications revealed in the Holy Quran',
      iconKey: 'quran',
    ),
    DhikrCategory(
      id: 'prophetic_duas',
      titleAr: 'أدعية نبوية',
      titleEn: 'Prophetic Duas',
      subtitleAr: 'جوامع الكلم من صحيح البخاري ومسلم',
      subtitleEn: 'Authentic Duas from Bukhari & Muslim',
      iconKey: 'dua',
    ),
  ];

  static const List<DhikrItem> allItems = [
    // ==================== MORNING ATHKAR ====================
    DhikrItem(
      id: 'm_01',
      categoryId: 'morning',
      arabicText:
          'ٱللَّهُ لَآ إِلَـٰهَ إِلَّا هُوَ ٱلْحَىُّ ٱلْقَيُّومُ ۚ لَا تَأْخُذُهُۥ سِنَةٌ وَلَا نَوْمٌ ۚ لَّهُۥ مَا فِى ٱلسَّمَـٰوَٰتِ وَمَا فِى ٱلْأَرْضِ ۗ مَن ذَا ٱلَّذِى يَشْفَعُ عِندَهُۥٓ إِلَّا بِإِذْنِهِۦ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَىْءٍ مِّنْ عِلْمِهِۦٓ إِلَّا بِمَا شَآءَ ۚ وَسِعَ كُرْسِيُّهُ ٱلسَّمَـٰوَٰتِ وَٱلْأَرْضَ ۖ وَلَا يَـُٔودُهُۥ حِفْظُهُمَا ۚ وَهُوَ ٱلْعَلِىُّ ٱلْعَظِيمُ',
      englishText:
          'Allah — there is no deity except Him, the Ever-Living, the Sustainer of all existence. Neither drowsiness overtakes Him nor sleep...',
      reference: 'سورة البقرة ٢٥٥ • حصن المسلم',
      virtueAr: 'من قالها حين يصبح أُجير من الجن حتى يمسي.',
      virtueEn: 'Whoever recites it in the morning is protected until evening.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'm_02',
      categoryId: 'morning',
      arabicText:
          'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ ﴿قُلْ هُوَ ٱللَّهُ أَحَدٌ ۝ ٱللَّهُ ٱلصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُن لَّهُۥ كُفُوًا أَحَدٌۢ﴾',
      englishText: 'Say, "He is Allah, [who is] One, Allah, the Eternal Refuge..."',
      reference: 'سورة الإخلاص • حصن المسلم',
      virtueAr: 'من قالها مع المعوذتين ثلاثاً حين يصبح وحين يمسي كفته من كل شيء.',
      virtueEn: 'Reciting Al-Ikhlas & Al-Mu’awwidhat three times suffices against all harm.',
      targetCount: 3,
    ),
    DhikrItem(
      id: 'm_03',
      categoryId: 'morning',
      arabicText:
          'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ ﴿قُلْ أَعُوذُ بِرَبِّ ٱلْفَلَقِ ۝ مِن شَرِّ مَا خَلَقَ ۝ وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ ۝ وَمِن شَرِّ ٱلنَّفَّـٰثَـٰتِ فِى ٱلْعُقَدِ ۝ وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ﴾',
      englishText: 'Say, "I seek refuge in the Lord of daybreak..."',
      reference: 'سورة الفلق • حصن المسلم',
      virtueAr: 'وقاية وحفظ من كل شر وحسد بإذن الله.',
      virtueEn: 'Seeking refuge in Allah from every evil and envy.',
      targetCount: 3,
    ),
    DhikrItem(
      id: 'm_04',
      categoryId: 'morning',
      arabicText:
          'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ ﴿قُلْ أَعُوذُ بِرَبِّ ٱلنَّاسِ ۝ مَلِكِ ٱلنَّاسِ ۝ إِلَـٰهِ ٱلنَّاسِ ۝ مِن شَرِّ ٱلْوَسْوَاسِ ٱلْخَنَّاسِ ۝ ٱلَّذِى يُوَسْوِسُ فِى صُدُورِ ٱلنَّاسِ ۝ مِنَ ٱلْجِنَّةِ وَٱلنَّاسِ﴾',
      englishText: 'Say, "I seek refuge in the Lord of mankind..."',
      reference: 'سورة الناس • حصن المسلم',
      virtueAr: 'تحصين للقلب من الوسواس والشرور.',
      virtueEn: 'Shielding the heart from whispers and harm.',
      targetCount: 3,
    ),
    DhikrItem(
      id: 'm_05',
      categoryId: 'morning',
      arabicText:
          'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ. رَبِّ أَسْأَلُكَ خَيْرَ مَا فِي هَذَا الْيَوْمِ وَخَيْرَ مَا بَعْدَهُ، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِي هَذَا الْيَوْمِ وَشَرِّ مَا بَعْدَهُ، رَبِّ أَعُوذُ بِكَ مِنَ الْكَسَلِ وَسُوءِ الْكِبَرِ، رَبِّ أَعُوذُ بِكَ مِنْ عَذَابٍ فِي النَّارِ وَعَذَابٍ فِي الْقَبْرِ.',
      englishText:
          'We have reached the morning and at this very time all sovereignty belongs to Allah, and all praise is for Allah...',
      reference: 'رواه مسلم • حصن المسلم',
      virtueAr: 'سؤال خير اليوم والاستعاذة من شره والكسل وعذاب النار والقبر.',
      virtueEn: 'Asking Allah for the good of this day and protection from harm.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'm_06',
      categoryId: 'morning',
      arabicText:
          'اللَّهُمَّ بِكَ أَصْبَحْنَا، وَبِكَ أَمْسَيْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ النُّشُورُ.',
      englishText:
          'O Allah, by Your leave we have reached the morning, and by Your leave we reach the evening, by You we live and die, and unto You is our resurrection.',
      reference: 'رواه الترمذي • حصن المسلم',
      virtueAr: 'تجديد التوكل على الله مع مطلع الصباح.',
      virtueEn: 'Renewing reliance upon Allah at daybreak.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'm_07',
      categoryId: 'morning',
      arabicText:
          'اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ.',
      englishText:
          'O Allah, You are my Lord, none has the right to be worshipped except You. You created me and I am Your servant...',
      reference: 'رواه البخاري • سيد الاستغفار',
      virtueAr: 'من قالها موقناً بها فمات من يومه دخل الجنة.',
      virtueEn: 'The Master Supplication for Forgiveness (Sayyid al-Istighfar).',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'm_08',
      categoryId: 'morning',
      arabicText:
          'اللَّهُمَّ عَافِنِي فِي بَدَنِي، اللَّهُمَّ عَافِنِي فِي سَمْعِي، اللَّهُمَّ عَافِنِي فِي بَصَرِي، لَا إِلَهَ إِلَّا أَنْتَ. اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْكُفْرِ وَالْفَقْرِ، وَأَعُوذُ بِكَ مِنْ عَذَابِ الْقَبْرِ، لَا إِلَهَ إِلَّا أَنْتَ.',
      englishText:
          'O Allah, grant my body health, O Allah, grant my hearing health, O Allah, grant my sight health. None has the right to be worshipped except You.',
      reference: 'رواه أبو داود • حصن المسلم',
      virtueAr: 'سؤال العافية في الجسد والسمع والبصر والدين.',
      virtueEn: 'Asking Allah for wellbeing in body, hearing, and sight.',
      targetCount: 3,
    ),
    DhikrItem(
      id: 'm_09',
      categoryId: 'morning',
      arabicText:
          'بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ.',
      englishText:
          'In the Name of Allah with whose Name nothing on earth or in heaven can cause harm, and He is the All-Hearing, the All-Knowing.',
      reference: 'رواه أبو داود والترمذي • حصن المسلم',
      virtueAr: 'من قالها ثلاثاً حين يصبح لم يضره شيء.',
      virtueEn: 'Whoever recites it three times shall not be harmed by anything.',
      targetCount: 3,
    ),
    DhikrItem(
      id: 'm_10',
      categoryId: 'morning',
      arabicText:
          'رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ نَبِيًّا.',
      englishText:
          'I am pleased with Allah as my Lord, with Islam as my religion, and with Muhammad (peace be upon him) as my Prophet.',
      reference: 'رواه أبو داود • حصن المسلم',
      virtueAr: 'من قالها ثلاثاً حين يصبح كان حقاً على الله أن يرضيه يوم القيامة.',
      virtueEn: 'Allah promises to please whoever recites this sincerely.',
      targetCount: 3,
    ),
    DhikrItem(
      id: 'm_11',
      categoryId: 'morning',
      arabicText:
          'يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ، أَصْلِحْ لِي شَأْنِي كُلَّهُ وَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ.',
      englishText:
          'O Ever-Living, O Sustainer, in Your mercy I seek relief. Rectify all of my affairs and do not leave me to myself even for the blink of an eye.',
      reference: 'رواه الحاكم • حصن المسلم',
      virtueAr: 'دعاء عظيم بالتوفيق وإصلاح الشأن كله.',
      virtueEn: 'Entrusting all affairs completely to Allah’s mercy.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'm_12',
      categoryId: 'morning',
      arabicText:
          'حَسْبِيَ اللَّهُ لَا إِلَهَ إِلَّا هُوَ عَلَيْهِ تَوَكَّلْتُ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ.',
      englishText:
          'Sufficient for me is Allah; there is no deity except Him. On Him I have relied, and He is the Lord of the Great Throne.',
      reference: 'رواه أبو داود • حصن المسلم',
      virtueAr: 'من قالها سبعاً كفاه الله ما أهمه من أمر الدنيا والآخرة.',
      virtueEn: 'Reciting seven times suffices one against all worries.',
      targetCount: 7,
    ),
    DhikrItem(
      id: 'm_13',
      categoryId: 'morning',
      arabicText:
          'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ.',
      englishText:
          'None has the right to be worshipped except Allah, alone, without partner. To Him belongs all sovereignty and praise, and He is over all things omnipotent.',
      reference: 'رواه البخاري ومسلم',
      virtueAr: 'كانت له عدل عشر رقاب، وكتبت له مائة حسنة، ومحيت عنه مائة سيئة، وكانت له حرزاً من الشيطان.',
      virtueEn: 'Immense reward and protection from Shaytan throughout the day.',
      targetCount: 10,
    ),
    DhikrItem(
      id: 'm_14',
      categoryId: 'morning',
      arabicText: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ.',
      englishText: 'Glory be to Allah and praise be to Him.',
      reference: 'رواه مسلم • حصن المسلم',
      virtueAr: 'حُطّت خطاياه وإن كانت مثل زبد البحر، ولم يأتِ أحد يوم القيامة بأفضل مما جاء به.',
      virtueEn: 'Sins are forgiven even if like the foam of the sea.',
      targetCount: 100,
    ),

    // ==================== EVENING ATHKAR ====================
    DhikrItem(
      id: 'e_01',
      categoryId: 'evening',
      arabicText:
          'ٱللَّهُ لَآ إِلَـٰهَ إِلَّا هُوَ ٱلْحَىُّ ٱلْقَيُّومُ ۚ لَا تَأْخُذُهُۥ سِنَةٌ وَلَا نَوْمٌ ۚ لَّهُۥ مَا فِى ٱلسَّمَـٰوَٰتِ وَمَا فِى ٱلْأَرْضِ ۗ مَن ذَا ٱلَّذِى يَشْفَعُ عِندَهُۥٓ إِلَّا بِإِذْنِهِۦ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَىْءٍ مِّنْ عِلْمِهِۦٓ إِلَّا بِمَا شَآءَ ۚ وَسِعَ كُرْسِيُّهُ ٱلسَّمَـٰوَٰتِ وَٱلْأَرْضَ ۖ وَلَا يَـُٔودُهُۥ حِفْظُهُمَا ۚ وَهُوَ ٱلْعَلِىُّ ٱلْعَظِيمُ',
      englishText:
          'Allah — there is no deity except Him, the Ever-Living, the Sustainer of all existence...',
      reference: 'سورة البقرة ٢٥٥ • حصن المسلم',
      virtueAr: 'من قالها حين يمسي أُجير من الجن حتى يصبح.',
      virtueEn: 'Protection throughout the night until morning.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'e_02',
      categoryId: 'evening',
      arabicText:
          'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ ﴿قُلْ هُوَ ٱللَّهُ أَحَدٌ ۝ ٱللَّهُ ٱلصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُن لَّهُۥ كُفُوًا أَحَدٌۢ﴾',
      englishText: 'Say, "He is Allah, [who is] One..."',
      reference: 'سورة الإخلاص • حصن المسلم',
      virtueAr: 'تكفيك من كل شيء حين تمسي.',
      virtueEn: 'Sufficient protection in the evening.',
      targetCount: 3,
    ),
    DhikrItem(
      id: 'e_03',
      categoryId: 'evening',
      arabicText:
          'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ ﴿قُلْ أَعُوذُ بِرَبِّ ٱلْفَلَقِ ۝ مِن شَرِّ مَا خَلَقَ ۝ وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ ۝ وَمِن شَرِّ ٱلنَّفَّـٰثَـٰتِ فِى ٱلْعُقَدِ ۝ وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ﴾',
      englishText: 'Say, "I seek refuge in the Lord of daybreak..."',
      reference: 'سورة الفلق • حصن المسلم',
      virtueAr: 'الاستعاذة بالله من شر الليل وما فيه.',
      virtueEn: 'Seeking protection from the harms of night.',
      targetCount: 3,
    ),
    DhikrItem(
      id: 'e_04',
      categoryId: 'evening',
      arabicText:
          'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ ﴿قُلْ أَعُوذُ بِرَبِّ ٱلنَّاسِ ۝ مَلِكِ ٱلنَّاسِ ۝ إِلَـٰهِ ٱلنَّاسِ ۝ مِن شَرِّ ٱلْوَسْوَاسِ ٱلْخَنَّاسِ ۝ ٱلَّذِى يُوَسْوِسُ فِى صُدُورِ ٱلنَّاسِ ۝ مِنَ ٱلْجِنَّةِ وَٱلنَّاسِ﴾',
      englishText: 'Say, "I seek refuge in the Lord of mankind..."',
      reference: 'سورة الناس • حصن المسلم',
      virtueAr: 'سكينة وأمان للقلب عند المساء.',
      virtueEn: 'Peace and shielding for the heart in the evening.',
      targetCount: 3,
    ),
    DhikrItem(
      id: 'e_05',
      categoryId: 'evening',
      arabicText:
          'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ. رَبِّ أَسْأَلُكَ خَيْرَ مَا فِي هَذِهِ اللَّيْلَةِ وَخَيْرَ مَا بَعْدَهَا، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِي هَذِهِ اللَّيْلَةِ وَشَرِّ مَا بَعْدَهَا، رَبِّ أَعُوذُ بِكَ مِنَ الْكَسَلِ وَسُوءِ الْكِبَرِ، رَبِّ أَعُوذُ بِكَ مِنْ عَذَابٍ فِي النَّارِ وَعَذَابٍ فِي الْقَبْرِ.',
      englishText:
          'We have reached the evening and at this very time all sovereignty belongs to Allah, and all praise is for Allah...',
      reference: 'رواه مسلم • حصن المسلم',
      virtueAr: 'سؤال خير الليلة والاستعاذة من شرها.',
      virtueEn: 'Asking Allah for the goodness of the night.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'e_06',
      categoryId: 'evening',
      arabicText:
          'اللَّهُمَّ بِكَ أَمْسَيْنَا، وَبِكَ أَصْبَحْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ الْمَصِيرُ.',
      englishText:
          'O Allah, by Your leave we have reached the evening, by Your leave we reach the morning, by You we live and die, and unto You is the return.',
      reference: 'رواه الترمذي • حصن المسلم',
      virtueAr: 'إقرار العبد بقدرة الله في كل حين.',
      virtueEn: 'Acknowledging Allah’s grace every evening.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'e_07',
      categoryId: 'evening',
      arabicText:
          'اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ.',
      englishText:
          'O Allah, You are my Lord, none has the right to be worshipped except You...',
      reference: 'رواه البخاري • سيد الاستغفار',
      virtueAr: 'من قالها حين يمسي موقناً بها فمات من ليلته دخل الجنة.',
      virtueEn: 'Sayyid al-Istighfar for the evening.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'e_08',
      categoryId: 'evening',
      arabicText:
          'اللَّهُمَّ عَافِنِي فِي بَدَنِي، اللَّهُمَّ عَافِنِي فِي سَمْعِي، اللَّهُمَّ عَافِنِي فِي بَصَرِي، لَا إِلَهَ إِلَّا أَنْتَ.',
      englishText:
          'O Allah, grant my body, hearing, and sight health. None has the right to be worshipped except You.',
      reference: 'رواه أبو داود • حصن المسلم',
      virtueAr: 'سؤال العافية التامة عند حلول المساء.',
      virtueEn: 'Asking for continued health and protection.',
      targetCount: 3,
    ),
    DhikrItem(
      id: 'e_09',
      categoryId: 'evening',
      arabicText:
          'أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ.',
      englishText:
          'I seek refuge in the perfect words of Allah from the evil of what He has created.',
      reference: 'رواه مسلم • حصن المسلم',
      virtueAr: 'حفظ من كل ضرر وهَامّة في الليل بإذن الله.',
      virtueEn: 'Protection from all harm during the night.',
      targetCount: 3,
    ),
    DhikrItem(
      id: 'e_10',
      categoryId: 'evening',
      arabicText:
          'بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ.',
      englishText:
          'In the Name of Allah with whose Name nothing on earth or in heaven can cause harm.',
      reference: 'رواه أبو داود والترمذي • حصن المسلم',
      virtueAr: 'لم يضره شيء بإذن الله.',
      virtueEn: 'Protection against all sudden affliction.',
      targetCount: 3,
    ),
    DhikrItem(
      id: 'e_11',
      categoryId: 'evening',
      arabicText:
          'رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ نَبِيًّا.',
      englishText:
          'I am pleased with Allah as my Lord, Islam as my religion, and Muhammad as my Prophet.',
      reference: 'رواه أبو داود • حصن المسلم',
      virtueAr: 'كان حقاً على الله أن يرضيه يوم القيامة.',
      virtueEn: 'Renewing contentment with faith.',
      targetCount: 3,
    ),
    DhikrItem(
      id: 'e_12',
      categoryId: 'evening',
      arabicText:
          'حَسْبِيَ اللَّهُ لَا إِلَهَ إِلَّا هُوَ عَلَيْهِ تَوَكَّلْتُ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ.',
      englishText:
          'Sufficient for me is Allah; there is no deity except Him. On Him I rely.',
      reference: 'رواه أبو داود • حصن المسلم',
      virtueAr: 'كفاه الله ما أهمه.',
      virtueEn: 'Peace of mind from all anxiety.',
      targetCount: 7,
    ),
    DhikrItem(
      id: 'e_13',
      categoryId: 'evening',
      arabicText:
          'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ.',
      englishText: 'O Allah, send peace and blessings upon our Prophet Muhammad.',
      reference: 'رواه الطبراني • حصن المسلم',
      virtueAr: 'من صلى عليّ حين يصبح عشراً وحين يمسي عشراً أدركته شفاعتي.',
      virtueEn: 'Attaining the intercession of the Prophet ﷺ.',
      targetCount: 10,
    ),
    DhikrItem(
      id: 'e_14',
      categoryId: 'evening',
      arabicText: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ.',
      englishText: 'Glory be to Allah and praise be to Him.',
      reference: 'رواه مسلم • حصن المسلم',
      virtueAr: 'مغفرة الذنوب ومضاعفة الحسنات.',
      virtueEn: 'Light on the tongue, heavy on the scale.',
      targetCount: 100,
    ),

    // ==================== AFTER-PRAYER ATHKAR ====================
    DhikrItem(
      id: 'p_01',
      categoryId: 'after_prayer',
      arabicText: 'أَسْتَغْفِرُ اللَّهَ.',
      englishText: 'I seek forgiveness from Allah.',
      reference: 'رواه مسلم • حصن المسلم',
      virtueAr: 'كان النبي ﷺ إذا انصرف من صلاته استغفر ثلاثاً.',
      virtueEn: 'Said three times immediately after Salam.',
      targetCount: 3,
    ),
    DhikrItem(
      id: 'p_02',
      categoryId: 'after_prayer',
      arabicText:
          'اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ، تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ.',
      englishText:
          'O Allah, You are Peace and from You comes peace. Blessed are You, O Possessor of majesty and honor.',
      reference: 'رواه مسلم • حصن المسلم',
      virtueAr: 'من أوائل الأذكار الثابتة بعد السلام من الصلاة.',
      virtueEn: 'Opening remembrance after concluding Salah.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'p_03',
      categoryId: 'after_prayer',
      arabicText:
          'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ. اللَّهُمَّ لَا مَانِعَ لِمَا أَعْطَيْتَ، وَلَا مُعْطِيَ لِمَا مَنَعْتَ، وَلَا يَنْفَعُ ذَا الْجَدِّ مِنْكَ الْجَدُّ.',
      englishText:
          'None has the right to be worshipped except Allah alone... O Allah, none can withhold what You give, and none can give what You withhold.',
      reference: 'رواه البخاري ومسلم',
      virtueAr: 'إعلان التوحيد والتسليم لقضاء الله.',
      virtueEn: 'Testimony of pure Tawheed after prayer.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'p_04',
      categoryId: 'after_prayer',
      arabicText: 'سُبْحَانَ اللَّهِ.',
      englishText: 'Glory be to Allah.',
      reference: 'رواه مسلم • حصن المسلم',
      virtueAr: 'غُفرت خطاياه وإن كانت مثل زبد البحر.',
      virtueEn: 'Recite 33 times after every obligatory prayer.',
      targetCount: 33,
    ),
    DhikrItem(
      id: 'p_05',
      categoryId: 'after_prayer',
      arabicText: 'الْحَمْدُ لِلَّهِ.',
      englishText: 'All praise is due to Allah.',
      reference: 'رواه مسلم • حصن المسلم',
      virtueAr: 'تملأ الميزان حمداً وشكراً لله.',
      virtueEn: 'Recite 33 times after every obligatory prayer.',
      targetCount: 33,
    ),
    DhikrItem(
      id: 'p_06',
      categoryId: 'after_prayer',
      arabicText: 'اللَّهُ أَكْبَرُ.',
      englishText: 'Allah is the Greatest.',
      reference: 'رواه مسلم • حصن المسلم',
      virtueAr: 'تمام التسبيحات التسع والتسعين.',
      virtueEn: 'Recite 33 times after every obligatory prayer.',
      targetCount: 33,
    ),
    DhikrItem(
      id: 'p_07',
      categoryId: 'after_prayer',
      arabicText:
          'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ.',
      englishText: 'Completing the hundred with the declaration of Tawheed.',
      reference: 'رواه مسلم • حصن المسلم',
      virtueAr: 'تتمة المائة بعد التسبيح والتحميد والتكبير.',
      virtueEn: 'Said once to complete the 100 remembrances.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'p_08',
      categoryId: 'after_prayer',
      arabicText:
          'ٱللَّهُ لَآ إِلَـٰهَ إِلَّا هُوَ ٱلْحَىُّ ٱلْقَيُّومُ ۚ لَا تَأْخُذُهُۥ سِنَةٌ وَلَا نَوْمٌ ۚ لَّهُۥ مَا فِى ٱلسَّمَـٰوَٰتِ وَمَا فِى ٱلْأَرْضِ ۗ مَن ذَا ٱلَّذِى يَشْفَعُ عِندَهُۥٓ إِلَّا بِإِذْنِهِۦ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَىْءٍ مِّنْ عِلْمِهِۦٓ إِلَّا بِمَا شَآءَ ۚ وَسِعَ كُرْسِيُّهُ ٱلسَّمَـٰوَٰتِ وَٱلْأَرْضَ ۖ وَلَا يَـُٔودُهُۥ حِفْظُهُمَا ۚ وَهُوَ ٱلْعَلِىُّ ٱلْعَظِيمُ',
      englishText: 'Ayat al-Kursi (Al-Baqarah 2:255).',
      reference: 'رواه النسائي • حصن المسلم',
      virtueAr: 'من قرأها دبر كل صلاة لم يمنعه من دخول الجنة إلا أن يموت.',
      virtueEn: 'Nothing stands between the reciter and Paradise except death.',
      targetCount: 1,
    ),

    // ==================== SLEEP & WAKE ATHKAR ====================
    DhikrItem(
      id: 's_01',
      categoryId: 'sleep_wake',
      arabicText: 'بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا.',
      englishText: 'In Your name, O Allah, I die and I live.',
      reference: 'رواه البخاري • حصن المسلم',
      virtueAr: 'يُقال عند وضع الجنب للنوم.',
      virtueEn: 'Recited when lying down to sleep.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 's_02',
      categoryId: 'sleep_wake',
      arabicText:
          'اللَّهُمَّ قِنِي عَذَابَكَ يَوْمَ تَبْعَثُ عِبَادَكَ.',
      englishText:
          'O Allah, protect me from Your punishment on the Day You resurrect Your servants.',
      reference: 'رواه أبو داود • حصن المسلم',
      virtueAr: 'كان النبي ﷺ يضع يده تحت خده الأيمن ويقولها ثلاثاً.',
      virtueEn: 'Recited three times before sleeping.',
      targetCount: 3,
    ),
    DhikrItem(
      id: 's_03',
      categoryId: 'sleep_wake',
      arabicText:
          'سُبْحَانَ اللَّهِ (٣٣)، وَالْحَمْدُ لِلَّهِ (٣٣)، وَاللَّهُ أَكْبَرُ (٣٤).',
      englishText: 'SubhanAllah (33), Alhamdulillah (33), Allahu Akbar (34).',
      reference: 'رواه البخاري ومسلم',
      virtueAr: 'خير لكما من خادم — وصية النبي ﷺ لفاطمة وعلي رضي الله عنهما.',
      virtueEn: 'Better than a helper — the Prophetic counsel before sleep.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 's_04',
      categoryId: 'sleep_wake',
      arabicText:
          'اللَّهُمَّ أَسْلَمْتُ نَفْسِي إِلَيْكَ، وَفَوَّضْتُ أَمْرِي إِلَيْكَ، وَوَجَّهْتُ وَجْهِي إِلَيْكَ، وَأَلْجَأْتُ ظَهْرِي إِلَيْكَ، رَغْبَةً وَرَهْبَةً إِلَيْكَ، لَا مَلْجَأَ وَلَا مَنْجَا مِنْكَ إِلَّا إِلَيْكَ، آمَنْتُ بِكِتَابِكَ الَّذِي أَنْزَلْتَ، وَبِنَبِيِّكَ الَّذِي أَرْسَلْتَ.',
      englishText:
          'O Allah, I submit my soul unto You, entrust my affair unto You, and turn my face unto You in hope and awe...',
      reference: 'رواه البخاري ومسلم',
      virtueAr: 'فإن مت من ليلتك فأنت على الفطرة.',
      virtueEn: 'If one dies that night, they pass upon the natural pure faith.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 's_05',
      categoryId: 'sleep_wake',
      arabicText:
          'الْحَمْدُ لِلَّهِ الَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا وَإِلَيْهِ النُّشُورُ.',
      englishText:
          'All praise is for Allah who gave us life after having taken it from us, and unto Him is the resurrection.',
      reference: 'رواه البخاري • عند الاستيقاظ',
      virtueAr: 'أول ما يذكر به العبد ربه عند استيقاظه.',
      virtueEn: 'Said upon waking from sleep.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 's_06',
      categoryId: 'sleep_wake',
      arabicText:
          'الْحَمْدُ لِلَّهِ الَّذِي عَافَانِي فِي جَسَدِي، وَرَدَّ عَلَيَّ رُوحِي، وَأَذِنَ لِي بِذِكْرِهِ.',
      englishText:
          'All praise is for Allah who restored my body’s health, returned my soul to me, and permitted me to remember Him.',
      reference: 'رواه الترمذي • حصن المسلم',
      virtueAr: 'شكر الله على نعمة العافية والحياة والذكر.',
      virtueEn: 'Gratitude for health, life, and the blessing of dhikr.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 's_07',
      categoryId: 'sleep_wake',
      arabicText:
          'بِاسْمِكَ رَبِّي وَضَعْتُ جَنْبِي، وَبِكَ أَرْفَعُهُ، فَإِنْ أَمْسَكْتَ نَفْسِي فَارْحَمْهَا، وَإِنْ أَرْسَلْتَهَا فَاحْفَظْهَا بِمَا تَحْفَظُ بِهِ عِبَادَكَ الصَّالِحِينَ.',
      englishText:
          'In Your name, my Lord, I lie down, and in Your name I rise. If You take my soul, have mercy upon it; if You release it, protect it as You protect Your righteous servants.',
      reference: 'رواه البخاري ومسلم',
      virtueAr: 'حفظ ورحمة من الله حال النوم.',
      virtueEn: 'Entrusting the soul to Allah during sleep.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 's_08',
      categoryId: 'sleep_wake',
      arabicText:
          'اللَّهُمَّ عَالِمَ الْغَيْبِ وَالشَّهَادَةِ فَاطِرَ السَّمَاوَاتِ وَالْأَرْضِ، رَبَّ كُلِّ شَيْءٍ وَمَلِيكَهُ، أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا أَنْتَ، أَعُوذُ بِكَ مِنْ شَرِّ نَفْسِي، وَمِنْ شَرِّ الشَّيْطَانِ وَشِرْكِهِ.',
      englishText:
          'O Allah, Knower of the unseen and the seen, Creator of the heavens and the earth, I seek refuge in You from the evil of my own soul and of Shaytan.',
      reference: 'رواه أبو داود والترمذي • حصن المسلم',
      virtueAr: 'يُقال صباحاً ومساءً وعند أخذ المضجع.',
      virtueEn: 'Protection from the whispers of the self and Shaytan.',
      targetCount: 1,
    ),

    // ==================== QURANIC DUAS ====================
    DhikrItem(
      id: 'q_01',
      categoryId: 'quran_duas',
      arabicText:
          'رَبَّنَآ ءَاتِنَا فِى ٱلدُّنْيَا حَسَنَةً وَفِى ٱلْـَٔاخِرَةِ حَسَنَةً وَقِنَا عَذَابَ ٱلنَّارِ',
      englishText:
          'Our Lord, grant us good in this world and good in the Hereafter, and protect us from the punishment of the Fire.',
      reference: 'سورة البقرة ٢٠١',
      virtueAr: 'أكثر دعاء النبي ﷺ كما ثبت في الصحيحين.',
      virtueEn: 'The most frequent supplication of the Prophet ﷺ.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'q_02',
      categoryId: 'quran_duas',
      arabicText:
          'رَبَّنَا لَا تُزِغْ قُلُوبَنَا بَعْدَ إِذْ هَدَيْتَنَا وَهَبْ لَنَا مِن لَّدُنكَ رَحْمَةً ۚ إِنَّكَ أَنتَ ٱلْوَهَّابُ',
      englishText:
          'Our Lord, let not our hearts deviate after You have guided us, and grant us mercy from Yourself. Indeed, You are the Bestower.',
      reference: 'سورة آل عمران ٨',
      virtueAr: 'دعاء الثبات على الهداية وطلب الرحمة.',
      virtueEn: 'Seeking steadfastness upon guidance.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'q_03',
      categoryId: 'quran_duas',
      arabicText:
          'رَبِّ ٱشْرَحْ لِى صَدْرِى ۝ وَيَسِّرْ لِىٓ أَمْرِى ۝ وَٱحْلُلْ عُقْدَةً مِّن لِّسَانِى ۝ يَفْقَهُوا۟ قَوْلِى',
      englishText:
          'My Lord, expand for me my breast, and ease for me my task, and untie the knot from my tongue so they may understand my speech.',
      reference: 'سورة طه ٢٥–٢٨',
      virtueAr: 'دعاء نبي الله موسى عليه السلام لطلب السكينة والتيسير.',
      virtueEn: 'The supplication of Prophet Musa (peace be upon him).',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'q_04',
      categoryId: 'quran_duas',
      arabicText:
          'لَّآ إِلَـٰهَ إِلَّآ أَنتَ سُبْحَـٰنَكَ إِنِّى كُنتُ مِنَ ٱلظَّـٰلِمِينَ',
      englishText:
          'There is no deity except You; exalted are You. Indeed, I have been of the wrongdoers.',
      reference: 'سورة الأنبياء ٨٧',
      virtueAr: 'دعوة ذي النون؛ لم يدع بها رجل مسلم في شيء قط إلا استجاب الله له.',
      virtueEn: 'The supplication of Prophet Yunus in times of distress.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'q_05',
      categoryId: 'quran_duas',
      arabicText: 'رَّبِّ زِدْنِى عِلْمًا',
      englishText: 'My Lord, increase me in knowledge.',
      reference: 'سورة طه ١١٤',
      virtueAr: 'طلب العلم النافع والبركة فيه.',
      virtueEn: 'Asking Allah for beneficial knowledge.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'q_06',
      categoryId: 'quran_duas',
      arabicText:
          'رَبَّنَا ٱغْفِرْ لَنَا ذُنُوبَنَا وَإِسْرَافَنَا فِىٓ أَمْرِنَا وَثَبِّتْ أَقْدَامَنَا وَٱنصُرْنَا عَلَى ٱلْقَوْمِ ٱلْكَـٰفِرِينَ',
      englishText:
          'Our Lord, forgive us our sins and the excess in our affairs, and plant firmly our feet...',
      reference: 'سورة آل عمران ١٤٧',
      virtueAr: 'دعاء المغفرة والثبات والنصر.',
      virtueEn: 'Asking for forgiveness and firmness.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'q_07',
      categoryId: 'quran_duas',
      arabicText:
          'رَبِّ هَبْ لِى حُكْمًا وَأَلْحِقْنِى بِٱلصَّـٰلِحِينَ ۝ وَٱجْعَل لِّى لِسَانَ صِدْقٍ فِى ٱلْـَٔاخِرِينَ',
      englishText:
          'My Lord, grant me wisdom and join me with the righteous, and grant me a reputation of honor among later generations.',
      reference: 'سورة الشعراء ٨٣–٨٤',
      virtueAr: 'من أدعية إبراهيم عليه السلام.',
      virtueEn: 'Supplication of Prophet Ibrahim (peace be upon him).',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'q_08',
      categoryId: 'quran_duas',
      arabicText:
          'رَبَّنَا هَبْ لَنَا مِنْ أَزْوَٰجِنَا وَذُرِّيَّـٰتِنَا قُرَّةَ أَعْيُنٍ وَٱجْعَلْنَا لِلْمُتَّقِينَ إِمَامًا',
      englishText:
          'Our Lord, grant us from among our spouses and offspring comfort to our eyes, and make us leaders for the righteous.',
      reference: 'سورة الفرقان ٧٤',
      virtueAr: 'دعاء عباد الرحمن للأسرة والذرية الصالحة.',
      virtueEn: 'Supplication for righteous spouses and children.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'q_09',
      categoryId: 'quran_duas',
      arabicText:
          'رَبِّ إِنِّى لِمَآ أَنزَلْتَ إِلَىَّ مِنْ خَيْرٍ فَقِيرٌ',
      englishText:
          'My Lord, indeed I am, for whatever good You would send down to me, in need.',
      reference: 'سورة القصص ٢٤',
      virtueAr: 'تذلل وافتقار إلى الله لطلب الرزق والفرج.',
      virtueEn: 'Humility before Allah seeking His bounty.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'q_10',
      categoryId: 'quran_duas',
      arabicText:
          'رَبَّنَآ أَفْرِغْ عَلَيْنَا صَبْرًا وَتَوَفَّنَا مُسْلِمِينَ',
      englishText:
          'Our Lord, pour upon us patience and let us die as Muslims [in submission to You].',
      reference: 'سورة الأعراف ١٢٦',
      virtueAr: 'طلب الصبر الجميل وحسن الخاتمة.',
      virtueEn: 'Asking for abundant patience and a blessed end.',
      targetCount: 1,
    ),

    // ==================== PROPHETIC DUAS ====================
    DhikrItem(
      id: 'n_01',
      categoryId: 'prophetic_duas',
      arabicText:
          'اللَّهُمَّ إِنِّي أَسْأَلُكَ الْهُدَى وَالتُّقَى وَالْعَفَافَ وَالْغِنَى.',
      englishText:
          'O Allah, I ask You for guidance, piety, chastity, and contentment/self-sufficiency.',
      reference: 'رواه مسلم',
      virtueAr: 'دعاء جامع لخير الدنيا والآخرة.',
      virtueEn: 'Comprehensive supplication uniting guidance and contentment.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'n_02',
      categoryId: 'prophetic_duas',
      arabicText:
          'اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْهَمِّ وَالْحَزَنِ، وَالْعَجْزِ وَالْكَسَلِ، وَالْبُخْلِ وَالْجُبْنِ، وَضَلَعِ الدَّيْنِ وَغَلَبَةِ الرِّجَالِ.',
      englishText:
          'O Allah, I seek refuge in You from anxiety and sorrow, weakness and laziness, miserliness and cowardice, the burden of debt and being overpowered by men.',
      reference: 'رواه البخاري',
      virtueAr: 'كان النبي ﷺ يكثر من الاستعاذة بها.',
      virtueEn: 'Relief from worry, sorrow, and overwhelming debt.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'n_03',
      categoryId: 'prophetic_duas',
      arabicText:
          'اللَّهُمَّ مُصَرِّفَ الْقُلُوبِ صَرِّفْ قُلُوبَنَا عَلَى طَاعَتِكَ.',
      englishText:
          'O Allah, Disposer of the hearts, turn our hearts toward Your obedience.',
      reference: 'رواه مسلم',
      virtueAr: 'طلب الثبات وصفاء القلب على الطاعة.',
      virtueEn: 'Keeping the heart steadfast in devotion.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'n_04',
      categoryId: 'prophetic_duas',
      arabicText:
          'اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي.',
      englishText:
          'O Allah, You are Forgiving and love forgiveness, so forgive me.',
      reference: 'رواه الترمذي • حصن المسلم',
      virtueAr: 'الدعاء المأثور في ليلة القدر وفي كل حين.',
      virtueEn: 'Taught to Aisha (may Allah be pleased with her) for Laylat al-Qadr.',
      targetCount: 3,
    ),
    DhikrItem(
      id: 'n_05',
      categoryId: 'prophetic_duas',
      arabicText:
          'اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ وَشُكْرِكَ وَحُسْنِ عِبَادَتِكَ.',
      englishText:
          'O Allah, help me to remember You, to give thanks to You, and to worship You in the best of manners.',
      reference: 'رواه أبو داود • حصن المسلم',
      virtueAr: 'وصية النبي ﷺ لمعاذ بن جبل رضي الله عنه.',
      virtueEn: 'Prophetic counsel to Mu’adh ibn Jabal.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'n_06',
      categoryId: 'prophetic_duas',
      arabicText:
          'اللَّهُمَّ أَصْلِحْ لِي دِينِي الَّذِي هُوَ عِصْمَةُ أَمْرِي، وَأَصْلِحْ لِي دُنْيَايَ الَّتِي فِيهَا مَعَاشِي، وَأَصْلِحْ لِي آخِرَتِي الَّتِي فِيهَا مَعَادِي، وَاجْعَلِ الْحَيَاةَ زِيَادَةً لِي فِي كُلِّ خَيْرٍ، وَاجْعَلِ الْمَوْتَ رَاحَةً لِي مِنْ كُلِّ شَرٍّ.',
      englishText:
          'O Allah, set right for me my religion which is the safeguard of my affairs, set right my worldly life, and set right my Hereafter...',
      reference: 'رواه مسلم',
      virtueAr: 'من جوامع الدعاء النبوي العظيمة.',
      virtueEn: 'A profound Prophetic prayer for religion, life, and the Hereafter.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'n_07',
      categoryId: 'prophetic_duas',
      arabicText:
          'اللَّهُمَّ إِنِّي أَسْأَلُكَ عِلْمًا نَافِعًا، وَرِزْقًا طَيِّبًا، وَعَمَلًا مُتَقَبَّلًا.',
      englishText:
          'O Allah, I ask You for beneficial knowledge, wholesome provision, and accepted deeds.',
      reference: 'رواه ابن ماجه • حصن المسلم',
      virtueAr: 'يُقال عقب السلام من صلاة الفجر.',
      virtueEn: 'Often recited after Fajr prayer.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'n_08',
      categoryId: 'prophetic_duas',
      arabicText:
          'اللَّهُمَّ رَحْمَتَكَ أَرْجُو فَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ، وَأَصْلِحْ لِي شَأْنِي كُلَّهُ، لَا إِلَهَ إِلَّا أَنْتَ.',
      englishText:
          'O Allah, Your mercy I hope for, so do not leave me to myself even for the blink of an eye, and rectify all of my affairs.',
      reference: 'رواه أبو داود • حصن المسلم',
      virtueAr: 'دعوات المكروب لطلب الفرج والطمأنينة.',
      virtueEn: 'Supplication for comfort and relief in hardship.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'n_09',
      categoryId: 'prophetic_duas',
      arabicText:
          'اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنْ زَوَالِ نِعْمَتِكَ، وَتَحَوُّلِ عَافِيَتِكَ، وَفُجَاءَةِ نِقْمَتِكَ، وَجَمِيعِ سَخَطِكَ.',
      englishText:
          'O Allah, I seek refuge in You from the decline of Your blessings, the passing of wellbeing, sudden punishment, and all Your displeasure.',
      reference: 'رواه مسلم',
      virtueAr: 'سؤال دوام النعم والعافية.',
      virtueEn: 'Seeking preservation of Allah’s blessings and wellbeing.',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'n_10',
      categoryId: 'prophetic_duas',
      arabicText:
          'اللَّهُمَّ اغْفِرْ لِي خَطِيئَتِي وَجَهْلِي، وَإِسْرَافِي فِي أَمْرِي، وَمَا أَنْتَ أَعْلَمُ بِهِ مِنِّي.',
      englishText:
          'O Allah, forgive my sins, my ignorance, my excess in my affairs, and all that You know better than I.',
      reference: 'رواه البخاري ومسلم',
      virtueAr: 'اعتراف العبد بضعفه وسؤال عفو الله الواسع.',
      virtueEn: 'Humble plea for Allah’s all-encompassing forgiveness.',
      targetCount: 1,
    ),
  ];

  static List<DhikrItem> itemsForCategory(String categoryId) =>
      allItems.where((item) => item.categoryId == categoryId).toList(growable: false);

  static DhikrCategory categoryById(String id) =>
      categories.firstWhere((c) => c.id == id, orElse: () => categories.first);
}
