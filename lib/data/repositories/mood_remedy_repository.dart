/// Authenticated Quranic & Prophetic remedies indexed by emotional state.
class MoodRemedy {
  final String id;
  final String titleAr;
  final String titleEn;
  final String subtitleAr;
  final String subtitleEn;
  final String iconName;
  final int accentHex;
  final String ayahAr;
  final String ayahRefAr;
  final String ayahRefEn;
  final String duaAr;
  final String duaEn;
  final String duaSourceAr;
  final String duaSourceEn;
  final String dhikrAr;
  final int dhikrTarget;

  const MoodRemedy({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.subtitleAr,
    required this.subtitleEn,
    required this.iconName,
    required this.accentHex,
    required this.ayahAr,
    required this.ayahRefAr,
    required this.ayahRefEn,
    required this.duaAr,
    required this.duaEn,
    required this.duaSourceAr,
    required this.duaSourceEn,
    required this.dhikrAr,
    required this.dhikrTarget,
  });

  String title({required bool isArabic}) => isArabic ? titleAr : titleEn;
  String subtitle({required bool isArabic}) =>
      isArabic ? subtitleAr : subtitleEn;
  String ayahRef({required bool isArabic}) => isArabic ? ayahRefAr : ayahRefEn;
  String dua({required bool isArabic}) => isArabic ? duaAr : duaEn;
  String duaSource({required bool isArabic}) =>
      isArabic ? duaSourceAr : duaSourceEn;
}

class MoodRemedyRepository {
  MoodRemedyRepository._();

  static const List<MoodRemedy> all = [
    MoodRemedy(
      id: 'anxiety',
      titleAr: 'قلق وتوتر',
      titleEn: 'Anxiety',
      subtitleAr: 'سكينة تهدّئ القلب وتعيد الطمأنينة',
      subtitleEn: 'Calm your heart with remembrance',
      iconName: 'air',
      accentHex: 0xFF3E7A65,
      ayahAr: 'أَلَا بِذِكْرِ ٱللَّهِ تَطْمَئِنُّ ٱلْقُلُوبُ',
      ayahRefAr: 'سورة الرعد • ٢٨',
      ayahRefEn: 'Surah Ar-Ra\'d • 13:28',
      duaAr:
          'اللهم إني أعوذ بك من الهم والحزن، والعجز والكسل، والبخل والجبن، وضلع الدين وغلبة الرجال',
      duaEn:
          'O Allah, I seek refuge in You from worry and grief, helplessness and laziness, stinginess and cowardice, the burden of debt and being overpowered by men.',
      duaSourceAr: 'رواه البخاري',
      duaSourceEn: 'Sahih al-Bukhari',
      dhikrAr: 'لَا إِلَهَ إِلَّا أَنْتَ سُبْحَانَكَ إِنِّي كُنْتُ مِنَ الظَّالِمِينَ',
      dhikrTarget: 33,
    ),
    MoodRemedy(
      id: 'sadness',
      titleAr: 'حزن وضيق',
      titleEn: 'Sadness',
      subtitleAr: 'تذكّر أن مع العسر يسراً قريباً',
      subtitleEn: 'With hardship comes ease',
      iconName: 'water_drop',
      accentHex: 0xFF4F6C91,
      ayahAr: 'فَإِنَّ مَعَ ٱلْعُسْرِ يُسْرًا ۝ إِنَّ مَعَ ٱلْعُسْرِ يُسْرًا',
      ayahRefAr: 'سورة الشرح • ٥-٦',
      ayahRefEn: 'Surah Ash-Sharh • 94:5-6',
      duaAr:
          'لا إله إلا الله العظيم الحليم، لا إله إلا الله رب العرش العظيم، لا إله إلا الله رب السماوات ورب الأرض ورب العرش الكريم',
      duaEn:
          'There is no god worthy of worship except Allah, the Magnificent, the Forbearing. There is no god except Allah, Lord of the Mighty Throne. There is no god except Allah, Lord of the heavens, Lord of the earth, and Lord of the Noble Throne.',
      duaSourceAr: 'متفق عليه (البخاري ومسلم)',
      duaSourceEn: 'Bukhari & Muslim',
      dhikrAr: 'يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ',
      dhikrTarget: 21,
    ),
    MoodRemedy(
      id: 'gratitude',
      titleAr: 'شكر وامتنان',
      titleEn: 'Gratitude',
      subtitleAr: 'قيّد النعم بالحمد والشكر ليزيدك الله',
      subtitleEn: 'Thank Allah and He will increase you',
      iconName: 'wb_sunny',
      accentHex: 0xFFC59B38,
      ayahAr: 'لَئِن شَكَرْتُمْ لَأَزِيدَنَّكُمْ',
      ayahRefAr: 'سورة إبراهيم • ٧',
      ayahRefEn: 'Surah Ibrahim • 14:7',
      duaAr:
          'اللهم ما أصبح بي من نعمة أو بأحد من خلقك فمنك وحدك لا شريك لك، فلك الحمد ولك الشكر',
      duaEn:
          'O Allah, whatever blessing has come to me or to any of Your creation is from You alone, with no partner. To You belongs all praise and gratitude.',
      duaSourceAr: 'رواه أبو داود',
      duaSourceEn: 'Sunan Abi Dawud',
      dhikrAr: 'الْحَمْدُ لِلَّهِ حَمْدًا كَثِيرًا طَيِّبًا مُبَارَكًا فِيهِ',
      dhikrTarget: 33,
    ),
    MoodRemedy(
      id: 'fatigue',
      titleAr: 'تعب وإرهاق',
      titleEn: 'Fatigue',
      subtitleAr: 'استمدّ القوة والتوفيق من الحي القيوم',
      subtitleEn: 'Draw strength from the Ever-Living',
      iconName: 'bedtime',
      accentHex: 0xFF7B6399,
      ayahAr: 'لَا يُكَلِّفُ ٱللَّهُ نَفْسًا إِلَّا وُسْعَهَا',
      ayahRefAr: 'سورة البقرة • ٢٨٦',
      ayahRefEn: 'Surah Al-Baqarah • 2:286',
      duaAr:
          'يا حي يا قيوم برحمتك أستغيث، أصلح لي شأني كله، ولا تكلني إلى نفسي طرفة عين',
      duaEn:
          'O Ever-Living, O Sustainer, in Your mercy I seek relief. Set right all of my affairs and do not leave me to myself even for the blink of an eye.',
      duaSourceAr: 'رواه النسائي والحاكم (حسنه الألباني)',
      duaSourceEn: 'An-Nasa\'i & Al-Hakim (Hasan)',
      dhikrAr: 'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
      dhikrTarget: 33,
    ),
    MoodRemedy(
      id: 'fear',
      titleAr: 'خوف واطمئنان',
      titleEn: 'Fear',
      subtitleAr: 'فوّض أمرك لله وتوكّل عليه حق توكله',
      subtitleEn: 'Entrust your affairs to Allah',
      iconName: 'shield',
      accentHex: 0xFF2E6B5E,
      ayahAr:
          'قُل لَّن يُصِيبَنَآ إِلَّا مَا كَتَبَ ٱللَّهُ لَنَا هُوَ مَوْلَىٰنَا ۚ وَعَلَى ٱللَّهِ فَلْيَتَوَكَّلِ ٱلْمُؤْمِنُونَ',
      ayahRefAr: 'سورة التوبة • ٥١',
      ayahRefEn: 'Surah At-Tawbah • 9:51',
      duaAr: 'حسبنا الله ونعم الوكيل',
      duaEn: 'Allah is sufficient for us, and He is the best Disposer of affairs.',
      duaSourceAr: 'رواه البخاري',
      duaSourceEn: 'Sahih al-Bukhari',
      dhikrAr: 'حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ',
      dhikrTarget: 33,
    ),
    MoodRemedy(
      id: 'confusion',
      titleAr: 'حيرة واستخارة',
      titleEn: 'Guidance',
      subtitleAr: 'اطلب الخيرة والتبصرة من علام الغيوب',
      subtitleEn: 'Seek clarity in your decisions',
      iconName: 'explore',
      accentHex: 0xFF45728A,
      ayahAr:
          'رَبِّ ٱشْرَحْ لِى صَدْرِى ۝ وَيَسِّرْ لِىٓ أَمْرِى ۝ وَٱحْلُلْ عُقْدَةً مِّن لِّسَانِى ۝ يَفْقَهُوا۟ قَوْلِى',
      ayahRefAr: 'سورة طه • ٢٥-٢٨',
      ayahRefEn: 'Surah Ta-Ha • 20:25-28',
      duaAr:
          'اللهم إني أستخيرك بعلمك، وأستقدرك بقدرتك، وأسألك من فضلك العظيم، فإنك تقدر ولا أقدر، وتعلم ولا أعلم، وأنت علام الغيوب',
      duaEn:
          'O Allah, I seek Your guidance by Your knowledge, and ability by Your power, and I ask You of Your immense favor. For You have power and I do not; You know and I do not; and You are the Knower of the unseen.',
      duaSourceAr: 'رواه البخاري',
      duaSourceEn: 'Sahih al-Bukhari',
      dhikrAr: 'رَبِّ اشْرَحْ لِي صَدْرِي وَيَسِّرْ لِي أَمْرِي',
      dhikrTarget: 21,
    ),
    MoodRemedy(
      id: 'repentance',
      titleAr: 'توبة ومغفرة',
      titleEn: 'Repentance',
      subtitleAr: 'باب الرحمة مفتوح لا يُغلق أبداً',
      subtitleEn: 'Never despair of Allah\'s mercy',
      iconName: 'spa',
      accentHex: 0xFF9F536E,
      ayahAr:
          'قُلْ يَـٰعِبَادِىَ ٱلَّذِينَ أَسْرَفُوا۟ عَلَىٰٓ أَنفُسِهِمْ لَا تَقْنَطُوا۟ مِن رَّحْمَةِ ٱللَّهِ ۚ إِنَّ ٱللَّهَ يَغْفِرُ ٱلذُّنُوبَ جَمِيعًا',
      ayahRefAr: 'سورة الزمر • ٥٣',
      ayahRefEn: 'Surah Az-Zumar • 39:53',
      duaAr:
          'اللهم أنت ربي لا إله إلا أنت، خلقتني وأنا عبدك، وأنا على عهدك ووعدك ما استطعت، أعوذ بك من شر ما صنعت، أبوء لك بنعمتك عليّ، وأبوء بذنبي فاغفر لي، فإنه لا يغفر الذنوب إلا أنت',
      duaEn:
          'O Allah, You are my Lord; there is no god except You. You created me and I am Your servant, upholding Your covenant and promise as best I can. I seek refuge in You from the evil I have done, I acknowledge Your favor upon me and confess my sin; forgive me, for none forgives sins except You.',
      duaSourceAr: 'رواه البخاري (سيد الاستغفار)',
      duaSourceEn: 'Sahih al-Bukhari (Sayyid al-Istighfar)',
      dhikrAr: 'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ',
      dhikrTarget: 100,
    ),
    MoodRemedy(
      id: 'rizq',
      titleAr: 'رزق وتيسير',
      titleEn: 'Provision',
      subtitleAr: 'أبواب الرزق تُفتح بالتقوى واليقين',
      subtitleEn: 'Doors open with taqwa and trust',
      iconName: 'volunteer_activism',
      accentHex: 0xFF3E7848,
      ayahAr:
          'وَمَن يَتَّقِ ٱللَّهَ يَجْعَل لَّهُۥ مَخْرَجًا ۝ وَيَرْزُقْهُ مِنْ حَيْثُ لَا يَحْتَسِبُ',
      ayahRefAr: 'سورة الطلاق • ٢-٣',
      ayahRefEn: 'Surah At-Talaq • 65:2-3',
      duaAr: 'اللهم اكفني بحلالك عن حرامك، وأغنني بفضلك عمن سواك',
      duaEn:
          'O Allah, suffice me with what You have made lawful over what You have forbidden, and enrich me by Your grace from needing anyone besides You.',
      duaSourceAr: 'رواه الترمذي',
      duaSourceEn: 'Jami\' at-Tirmidhi',
      dhikrAr: 'اللَّهُمَّ ارْزُقْنِي مِنْ فَضْلِكَ الْوَاسِعِ',
      dhikrTarget: 33,
    ),
  ];

  static MoodRemedy byId(String id) {
    return all.firstWhere((e) => e.id == id, orElse: () => all.first);
  }
}
