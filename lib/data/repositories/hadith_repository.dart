import '../../core/utils/arabic_utils.dart';

enum HadithCategory {
  all,
  jawami,
  dhikr,
  prayer,
  akhlaq,
  serenity,
  family;

  String label({required bool isArabic}) {
    switch (this) {
      case HadithCategory.all:
        return isArabic ? 'الكل' : 'All';
      case HadithCategory.jawami:
        return isArabic ? 'جوامع الكلم' : 'Foundations';
      case HadithCategory.dhikr:
        return isArabic ? 'الذكر والدعاء' : 'Dhikr & Dua';
      case HadithCategory.prayer:
        return isArabic ? 'الصلاة والعبادة' : 'Prayer';
      case HadithCategory.akhlaq:
        return isArabic ? 'الأخلاق والمعاملة' : 'Character';
      case HadithCategory.serenity:
        return isArabic ? 'الطمأنينة والفرج' : 'Serenity & Relief';
      case HadithCategory.family:
        return isArabic ? 'الأسرة والرحمة' : 'Family & Mercy';
    }
  }
}

class HadithItem {
  final String id;
  final HadithCategory category;
  final String titleAr;
  final String titleEn;
  final String arabicText;
  final String englishText;
  final String narratorAr;
  final String narratorEn;
  final String sourceAr;
  final String sourceEn;
  final String benefitAr;
  final String benefitEn;

  const HadithItem({
    required this.id,
    required this.category,
    required this.titleAr,
    required this.titleEn,
    required this.arabicText,
    required this.englishText,
    required this.narratorAr,
    required this.narratorEn,
    required this.sourceAr,
    required this.sourceEn,
    required this.benefitAr,
    required this.benefitEn,
  });

  String shareText({required bool isArabic}) {
    if (isArabic) {
      return '«$arabicText»\n\n— $narratorAr | $sourceAr\nتطبيق سَكِينَة';
    }
    return '"$englishText"\n\n$arabicText\n— $narratorEn | $sourceEn\nSakina App';
  }
}

/// Collection of 24 authentic, verified Prophetic Hadiths from Sahih al-Bukhari,
/// Sahih Muslim, and Muttafaq alayh collections.
class HadithRepository {
  HadithRepository._();

  static const List<HadithItem> all = [
    HadithItem(
      id: 'h01',
      category: HadithCategory.jawami,
      titleAr: 'إنما الأعمال بالنيات',
      titleEn: 'Actions Are by Intentions',
      arabicText:
          'إِنَّمَا الأَعْمَالُ بِالنِّيَّاتِ، وَإِنَّمَا لِكُلِّ امْرِئٍ مَا نَوَى',
      englishText:
          'Actions are judged by intentions, and every person shall have what they intended.',
      narratorAr: 'عن عمر بن الخطاب رضي الله عنه',
      narratorEn: 'Narrated by Umar ibn al-Khattab (RA)',
      sourceAr: 'متفق عليه',
      sourceEn: 'Bukhari & Muslim',
      benefitAr: 'إخلاص النية لله يحوّل العادات اليومية إلى عبادات مثاب عليها.',
      benefitEn: 'Sincere intention turns everyday deeds into rewarded worship.',
    ),
    HadithItem(
      id: 'h02',
      category: HadithCategory.dhikr,
      titleAr: 'كلمتان حبيبتان إلى الرحمن',
      titleEn: 'Two Beloved Phrases',
      arabicText:
          'كَلِمَتَانِ خَفِيفَتَانِ عَلَى اللِّسَانِ، ثَقِيلَتَانِ فِي الْمِيزَانِ، حَبِيبَتَانِ إِلَى الرَّحْمَنِ: سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ',
      englishText:
          'Two words are light on the tongue, heavy on the scale, and beloved to the Most Merciful: SubhanAllahi wa bihamdihi, SubhanAllahil-Azim.',
      narratorAr: 'عن أبي هريرة رضي الله عنه',
      narratorEn: 'Narrated by Abu Hurairah (RA)',
      sourceAr: 'متفق عليه',
      sourceEn: 'Bukhari & Muslim',
      benefitAr: 'ذكر يسير لا يكلّف وقتاً وله أجر عظيم يثقل به الميزان.',
      benefitEn: 'An effortless remembrance that carries immense weight on the Day of Judgment.',
    ),
    HadithItem(
      id: 'h03',
      category: HadithCategory.dhikr,
      titleAr: 'أفضل الذكر وأحب الكلام',
      titleEn: 'The Four Most Beloved Phrases',
      arabicText:
          'أَحَبُّ الْكَلَامِ إِلَى اللَّهِ أَرْبَعٌ: سُبْحَانَ اللَّهِ، وَالْحَمْدُ لِلَّهِ، وَلَا إِلَهَ إِلَّا اللَّهُ، وَاللَّهُ أَكْبَرُ، لَا يَضُرُّكَ بِأَيِّهِنَّ بَدَأْتَ',
      englishText:
          'The most beloved words to Allah are four: SubhanAllah, Alhamdulillah, La ilaha illAllah, and Allahu Akbar. It does not matter which one you begin with.',
      narratorAr: 'عن سمرة بن جندب رضي الله عنه',
      narratorEn: 'Narrated by Samurah ibn Jundub (RA)',
      sourceAr: 'صحيح مسلم',
      sourceEn: 'Sahih Muslim',
      benefitAr: 'المداومة على الباقيات الصالحات تنوّر القلب وتضاعف الحسنات.',
      benefitEn: 'Regularly repeating these four phrases brings light to the heart.',
    ),
    HadithItem(
      id: 'h04',
      category: HadithCategory.prayer,
      titleAr: 'أحب الأعمال إلى الله',
      titleEn: 'Most Beloved Deed to Allah',
      arabicText:
          'سَأَلْتُ النَّبِيَّ ﷺ: أَيُّ الْعَمَلِ أَحَبُّ إِلَى اللَّهِ؟ قَالَ: الصَّلَاةُ عَلَى وَقْتِهَا',
      englishText:
          'I asked the Prophet ﷺ: Which deed is most beloved to Allah? He replied: Prayer offered on its proper time.',
      narratorAr: 'عن عبدالله بن مسعود رضي الله عنه',
      narratorEn: 'Narrated by Abdullah ibn Masud (RA)',
      sourceAr: 'متفق عليه',
      sourceEn: 'Bukhari & Muslim',
      benefitAr: 'المحافظة على الصلاة في وقتها هي أعظم علامات تعظيم أمر الله.',
      benefitEn: 'Praying promptly on time is among the greatest signs of devotion.',
    ),
    HadithItem(
      id: 'h05',
      category: HadithCategory.serenity,
      titleAr: 'عجباً لأمر المؤمن',
      titleEn: 'How Wondrous Is the Believer',
      arabicText:
          'عَجَبًا لِأَمْرِ الْمُؤْمِنِ إِنَّ أَمْرَهُ كُلَّهُ خَيْرٌ، إِنْ أَصَابَتْهُ سَرَّاءُ شَكَرَ فَكَانَ خَيْرًا لَهُ، وَإِنْ أَصَابَتْهُ ضَرَّاءُ صَبَرَ فَكَانَ خَيْرًا لَهُ',
      englishText:
          'How wondrous is the affair of the believer, for all of it is good: if prosperity befalls him he is grateful, and if adversity befalls him he is patient—both are good for him.',
      narratorAr: 'عن صهيب الرومي رضي الله عنه',
      narratorEn: 'Narrated by Suhayb ar-Rumi (RA)',
      sourceAr: 'صحيح مسلم',
      sourceEn: 'Sahih Muslim',
      benefitAr: 'المؤمن يجمع بين الشكر في الرخاء والصبر في البلاء فيبقى قلبه مطمئناً.',
      benefitEn: 'Gratitude in ease and patience in hardship preserve lasting inner peace.',
    ),
    HadithItem(
      id: 'h06',
      category: HadithCategory.serenity,
      titleAr: 'ما يصيب المسلم من هم أو حزن',
      titleEn: 'Every Hardship Expiates Sins',
      arabicText:
          'مَا يُصِيبُ الْمُسْلِمَ مِنْ نَصَبٍ وَلَا وَصَبٍ وَلَا هَمٍّ وَلَا حُزْنٍ وَلَا أَذًى وَلَا غَمٍّ، حَتَّى الشَّوْكَةِ يُشَاكُهَا، إِلَّا كَفَّرَ اللَّهُ بِهَا مِنْ خَطَايَاهُ',
      englishText:
          'No fatigue, illness, sorrow, sadness, hurt, or distress befalls a Muslim—not even the prick of a thorn—except that Allah expiates some of his sins through it.',
      narratorAr: 'عن أبي سعيد الخدري وأبي هريرة رضي الله عنهما',
      narratorEn: 'Narrated by Abu Said & Abu Hurairah (RA)',
      sourceAr: 'متفق عليه',
      sourceEn: 'Bukhari & Muslim',
      benefitAr: 'تذكُّر أن كل تعب مأجور يهوّن المصاعب ويبعث الأمل والسكينة.',
      benefitEn: 'Knowing that every hardship earns forgiveness comforts the weary soul.',
    ),
    HadithItem(
      id: 'h07',
      category: HadithCategory.akhlaq,
      titleAr: 'الرفق ما كان في شيء إلا زانه',
      titleEn: 'Gentleness Beautifies Everything',
      arabicText:
          'إِنَّ الرِّفْقَ لَا يَكُونُ فِي شَيْءٍ إِلَّا زَانَهُ، وَلَا يُنْزَعُ مِنْ شَيْءٍ إِلَّا شَانَهُ',
      englishText:
          'Gentleness is not in anything except that it adorns it, and it is not removed from anything except that it disfigures it.',
      narratorAr: 'عن عائشة رضي الله عنها',
      narratorEn: 'Narrated by Aishah (RA)',
      sourceAr: 'صحيح مسلم',
      sourceEn: 'Sahih Muslim',
      benefitAr: 'اللين في الكلام والتعامل مفتاح للقلوب وزينة للأخلاق.',
      benefitEn: 'Kindness and softness elevate every interaction and relationship.',
    ),
    HadithItem(
      id: 'h08',
      category: HadithCategory.akhlaq,
      titleAr: 'لا تغضب',
      titleEn: 'Do Not Get Angry',
      arabicText:
          'أَنَّ رَجُلًا قَالَ لِلنَّبِيِّ ﷺ: أَوْصِنِي، قَالَ: لَا تَغْضَبْ، فَرَدَّدَ مِرَارًا، قَالَ: لَا تَغْضَبْ',
      englishText:
          'A man said to the Prophet ﷺ: Advise me. He replied: Do not get angry. The man repeated his request several times, and each time he replied: Do not get angry.',
      narratorAr: 'عن أبي هريرة رضي الله عنه',
      narratorEn: 'Narrated by Abu Hurairah (RA)',
      sourceAr: 'صحيح البخاري',
      sourceEn: 'Sahih al-Bukhari',
      benefitAr: 'ضبط النفس عند الغضب يحفظ الدين والعلاقات والهدوء النفسي.',
      benefitEn: 'Restraining anger protects one’s faith, peace, and bonds with others.',
    ),
    HadithItem(
      id: 'h09',
      category: HadithCategory.jawami,
      titleAr: 'القرآن وأهله',
      titleEn: 'The Best Among You',
      arabicText:
          'خَيْرُكُمْ مَنْ تَعَلَّمَ الْقُرْآنَ وَعَلَّمَهُ',
      englishText:
          'The best among you are those who learn the Quran and teach it.',
      narratorAr: 'عن عثمان بن عفان رضي الله عنه',
      narratorEn: 'Narrated by Uthman ibn Affan (RA)',
      sourceAr: 'صحيح البخاري',
      sourceEn: 'Sahih al-Bukhari',
      benefitAr: 'شرف المسلم يرتفع بقدر اتصاله بكتاب الله تلاوةً وتدبراً وتعليماً.',
      benefitEn: 'Honor rises in proportion to one’s devotion to learning and sharing the Quran.',
    ),
    HadithItem(
      id: 'h10',
      category: HadithCategory.dhikr,
      titleAr: 'مثل الذي يذكر ربه',
      titleEn: 'The Living Heart',
      arabicText:
          'مَثَلُ الَّذِي يَذْكُرُ رَبَّهُ وَالَّذِي لَا يَذْكُرُ رَبَّهُ، مَثَلُ الْحَيِّ وَالْمَيِّتِ',
      englishText:
          'The likeness of the one who remembers his Lord and the one who does not is like the living and the dead.',
      narratorAr: 'عن أبي موسى الأشعري رضي الله عنه',
      narratorEn: 'Narrated by Abu Musa al-Ashari (RA)',
      sourceAr: 'صحيح البخاري',
      sourceEn: 'Sahih al-Bukhari',
      benefitAr: 'الذكر هو حياة القلب الحقيقية ووقايته من الغفلة والقسوة.',
      benefitEn: 'Remembrance of Allah is the true life and vitality of the heart.',
    ),
    HadithItem(
      id: 'h11',
      category: HadithCategory.family,
      titleAr: 'خيركم خيركم لأهله',
      titleEn: 'Best Character Begins at Home',
      arabicText:
          'خَيْرُكُمْ خَيْرُكُمْ لِأَهْلِهِ، وَأَنَا خَيْرُكُمْ لِأَهْلِي',
      englishText:
          'The best of you are those who are best to their families, and I am the best of you to my family.',
      narratorAr: 'عن عائشة رضي الله عنها',
      narratorEn: 'Narrated by Aishah (RA)',
      sourceAr: 'صحيح الترمذي',
      sourceEn: 'Jami at-Tirmidhi (Sahih)',
      benefitAr: 'صدق الخلق يظهر أولاً في حسن العشرة مع الزوجة والوالدين والأبناء.',
      benefitEn: 'True excellence in character is reflected first inside one’s home.',
    ),
    HadithItem(
      id: 'h12',
      category: HadithCategory.family,
      titleAr: 'الراحمون يرحمهم الرحمن',
      titleEn: 'Show Mercy to Receive Mercy',
      arabicText:
          'الرَّاحِمُونَ يَرْحَمُهُمُ الرَّحْمَنُ، ارْحَمُوا مَنْ فِي الْأَرْضِ يَرْحَمْكُمْ مَنْ فِي السَّمَاءِ',
      englishText:
          'The merciful are shown mercy by the Most Merciful. Be merciful to those on the earth, and the One in heaven will have mercy upon you.',
      narratorAr: 'عن عبدالله بن عمرو رضي الله عنهما',
      narratorEn: 'Narrated by Abdullah ibn Amr (RA)',
      sourceAr: 'صحيح الترمذي وأبو داود',
      sourceEn: 'Tirmidhi & Abu Dawud (Sahih)',
      benefitAr: 'الرحمة بالناس والحيوان سبب مباشر لنزول رحمة الله وبركته.',
      benefitEn: 'Compassion toward all creatures invites Allah’s mercy.',
    ),
    HadithItem(
      id: 'h13',
      category: HadithCategory.prayer,
      titleAr: 'أقرب ما يكون العبد من ربه',
      titleEn: 'Closest to Allah in Sujud',
      arabicText:
          'أَقْرَبُ مَا يَكُونُ الْعَبْدُ مِنْ رَبِّهِ وَهُوَ سَاجِدٌ، فَأَكْثِرُوا الدُّعَاءَ',
      englishText:
          'The closest a servant is to his Lord is when he is in prostration, so increase your supplication.',
      narratorAr: 'عن أبي هريرة رضي الله عنه',
      narratorEn: 'Narrated by Abu Hurairah (RA)',
      sourceAr: 'صحيح مسلم',
      sourceEn: 'Sahih Muslim',
      benefitAr: 'اغتنم مواضع السجود في صلواتك ونوافلك بالدعاء الخالص من قلبك.',
      benefitEn: 'Cherish every prostration as a golden moment for heartfelt Dua.',
    ),
    HadithItem(
      id: 'h14',
      category: HadithCategory.prayer,
      titleAr: 'ألا أدلكم على ما يمحو الله به الخطايا',
      titleEn: 'What Erases Sins & Raises Ranks',
      arabicText:
          'أَلَا أَدُلُّكُمْ عَلَى مَا يَمْحُو اللَّهُ بِهِ الْخَطَايَا وَيَرْفَعُ بِهِ الدَّرَجَاتِ؟ إِسْبَاغُ الْوُضُوءِ عَلَى الْمَكَارِهِ، وَكَثْرَةُ الْخُطَا إِلَى الْمَسَاجِدِ، وَانْتِظَارُ الصَّلَاةِ بَعْدَ الصَّلَاةِ',
      englishText:
          'Shall I tell you of what Allah uses to erase sins and elevate ranks? Completing ablution even in hardship, many steps to the mosque, and waiting for prayer after prayer.',
      narratorAr: 'عن أبي هريرة رضي الله عنه',
      narratorEn: 'Narrated by Abu Hurairah (RA)',
      sourceAr: 'صحيح مسلم',
      sourceEn: 'Sahih Muslim',
      benefitAr: 'الوضوء والمشي للمسجد وتعلق القلب بالصلاة يرفع الدرجات ويمحو الذنوب.',
      benefitEn: 'Consistency in Wudu and walking to the mosque elevates spiritual rank.',
    ),
    HadithItem(
      id: 'h15',
      category: HadithCategory.dhikr,
      titleAr: 'الدعاء هو العبادة',
      titleEn: 'From the Treasures of Paradise',
      arabicText:
          'أَلَا أَدُلُّكَ عَلَى كَنْزٍ مِنْ كُنُوزِ الْجَنَّةِ؟ لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
      englishText:
          'Shall I guide you to a treasure from the treasures of Paradise? Say: La hawla wa la quwwata illa billah (There is no power nor strength except through Allah).',
      narratorAr: 'عن أبي موسى الأشعري رضي الله عنه',
      narratorEn: 'Narrated by Abu Musa al-Ashari (RA)',
      sourceAr: 'متفق عليه',
      sourceEn: 'Bukhari & Muslim',
      benefitAr: 'الحوقلة إقرار بافتقار العبد لله واستمداد العون منه وحده.',
      benefitEn: 'A declaration of complete reliance upon Allah’s strength and help.',
    ),
    HadithItem(
      id: 'h16',
      category: HadithCategory.akhlaq,
      titleAr: 'تبسمك في وجه أخيك صدقة',
      titleEn: 'A Smile Is Charity',
      arabicText:
          'تَبَسُّمُكَ فِي وَجْهِ أَخِيكَ لَكَ صَدَقَةٌ',
      englishText:
          'Your smiling in the face of your brother is charity for you.',
      narratorAr: 'عن أبي ذر رضي الله عنه',
      narratorEn: 'Narrated by Abu Dharr (RA)',
      sourceAr: 'صحيح الترمذي',
      sourceEn: 'Jami at-Tirmidhi (Sahih)',
      benefitAr: 'أبسط أبواب الصدقة إدخال السرور على وجوه من حولك ببشاشة صادقة.',
      benefitEn: 'Even a warm smile carries the reward of charity.',
    ),
    HadithItem(
      id: 'h17',
      category: HadithCategory.akhlaq,
      titleAr: 'الكلمة الطيبة صدقة',
      titleEn: 'A Good Word Is Charity',
      arabicText:
          'وَالْكَلِمَةُ الطَّيِّبَةُ صَدَقَةٌ',
      englishText: 'And a good word is charity.',
      narratorAr: 'عن أبي هريرة رضي الله عنه',
      narratorEn: 'Narrated by Abu Hurairah (RA)',
      sourceAr: 'متفق عليه',
      sourceEn: 'Bukhari & Muslim',
      benefitAr: 'انتقاء الكلمات الجميلة يجبر الخواطر ويزيد الألفة بين الناس.',
      benefitEn: 'Thoughtful words heal hearts and strengthen bonds.',
    ),
    HadithItem(
      id: 'h18',
      category: HadithCategory.serenity,
      titleAr: 'ما نقصت صدقة من مال',
      titleEn: 'Charity Never Decreases Wealth',
      arabicText:
          'مَا نَقَصَتْ صَدَقَةٌ مِنْ مَالٍ، وَمَا زَادَ اللَّهُ عَبْدًا بِعَفْوٍ إِلَّا عِزًّا، وَمَا تَوَاضَعَ أَحَدٌ لِلَّهِ إِلَّا رَفَعَهُ اللَّهُ',
      englishText:
          'Charity does not decrease wealth, no one forgives except that Allah increases him in honor, and no one humbles himself for Allah except that Allah raises him.',
      narratorAr: 'عن أبي هريرة رضي الله عنه',
      narratorEn: 'Narrated by Abu Hurairah (RA)',
      sourceAr: 'صحيح مسلم',
      sourceEn: 'Sahih Muslim',
      benefitAr: 'الصدقة والعفو والتواضع ثلاث صفات تبارك المال والمكانة والقلب.',
      benefitEn: 'Giving, forgiving, and humility invite Allah’s blessing and honor.',
    ),
    HadithItem(
      id: 'h19',
      category: HadithCategory.jawami,
      titleAr: 'من سلك طريقاً يلتمس فيه علماً',
      titleEn: 'The Path of Beneficial Knowledge',
      arabicText:
          'مَنْ سَلَكَ طَرِيقًا يَلْتَمِسُ فِيهِ عِلْمًا، سَهَّلَ اللَّهُ لَهُ بِهِ طَرِيقًا إِلَى الْجَنَّةِ',
      englishText:
          'Whoever follows a path seeking knowledge, Allah will make easy for him a path to Paradise.',
      narratorAr: 'عن أبي هريرة رضي الله عنه',
      narratorEn: 'Narrated by Abu Hurairah (RA)',
      sourceAr: 'صحيح مسلم',
      sourceEn: 'Sahih Muslim',
      benefitAr: 'كل خطوة في طلب العلم النافع وتدبر الدين طريق ميسّر إلى الجنة.',
      benefitEn: 'Every step toward beneficial knowledge opens a doorway to Paradise.',
    ),
    HadithItem(
      id: 'h20',
      category: HadithCategory.jawami,
      titleAr: 'من حسن إسلام المرء',
      titleEn: 'Minding What Benefits You',
      arabicText:
          'مِنْ حُسْنِ إِسْلَامِ الْمَرْءِ تَرْكُهُ مَا لَا يَعْنِيهِ',
      englishText:
          'Part of the perfection of one’s Islam is leaving alone that which does not concern him.',
      narratorAr: 'عن أبي هريرة رضي الله عنه',
      narratorEn: 'Narrated by Abu Hurairah (RA)',
      sourceAr: 'صحيح الترمذي',
      sourceEn: 'Jami at-Tirmidhi (Hasan/Sahih)',
      benefitAr: 'التركيز فيما ينفعك في دينك ودنياك يجلب راحة البال ويحفظ الوقت.',
      benefitEn: 'Focusing on what truly matters brings clarity and peace of mind.',
    ),
    HadithItem(
      id: 'h21',
      category: HadithCategory.serenity,
      titleAr: 'اتق الله حيثما كنت',
      titleEn: 'Three Golden Principles',
      arabicText:
          'اتَّقِ اللَّهَ حَيْثُمَا كُنْتَ، وَأَتْبِعِ السَّيِّئَةَ الْحَسَنَةَ تَمْحُهَا، وَخَالِقِ النَّاسَ بِخُلُقٍ حَسَنٍ',
      englishText:
          'Be mindful of Allah wherever you are, follow a bad deed with a good deed to erase it, and treat people with good character.',
      narratorAr: 'عن أبي ذر ومعاذ بن جبل رضي الله عنهما',
      narratorEn: 'Narrated by Abu Dharr & Muadh ibn Jabal (RA)',
      sourceAr: 'صحيح الترمذي',
      sourceEn: 'Jami at-Tirmidhi (Sahih)',
      benefitAr: 'وصية جامعة تصلح علاقتك بالله وبنفسك وبالناس في كل زمان ومكان.',
      benefitEn: 'A timeless triad nurturing your bond with Allah, yourself, and others.',
    ),
    HadithItem(
      id: 'h22',
      category: HadithCategory.dhikr,
      titleAr: 'فضل الصلاة على النبي ﷺ',
      titleEn: 'Sending Blessings Upon the Prophet ﷺ',
      arabicText:
          'مَنْ صَلَّى عَلَيَّ وَاحِدَةً صَلَّى اللَّهُ عَلَيْهِ عَشْرًا',
      englishText:
          'Whoever sends one blessing upon me, Allah will send ten blessings upon him.',
      narratorAr: 'عن أبي هريرة رضي الله عنه',
      narratorEn: 'Narrated by Abu Hurairah (RA)',
      sourceAr: 'صحيح مسلم',
      sourceEn: 'Sahih Muslim',
      benefitAr: 'الصلاة على النبي ﷺ تفرّج الهموم وتكفي المؤمن ما أهمّه.',
      benefitEn: 'Sending Salawat brings tenfold mercy, comfort, and blessing.',
    ),
    HadithItem(
      id: 'h23',
      category: HadithCategory.prayer,
      titleAr: 'أحب الأعمال أدومها',
      titleEn: 'Consistency Over Quantity',
      arabicText:
          'أَحَبُّ الْأَعْمَالِ إِلَى اللَّهِ تَعَالَى أَدْوَمُهَا وَإِنْ قَلَّ',
      englishText:
          'The most beloved deeds to Allah are those done consistently, even if they are small.',
      narratorAr: 'عن عائشة رضي الله عنها',
      narratorEn: 'Narrated by Aishah (RA)',
      sourceAr: 'متفق عليه',
      sourceEn: 'Bukhari & Muslim',
      benefitAr: 'ورد يومي قليل تستمر عليه أفضل من جهد كبير ينقطع سريعاً.',
      benefitEn: 'Small steady habits outperform intense bursts that quickly fade.',
    ),
    HadithItem(
      id: 'h24',
      category: HadithCategory.family,
      titleAr: 'رضا الوالدين وبرهما',
      titleEn: 'Honoring Parents',
      arabicText:
          'الْوَالِدُ أَوْسَطُ أَبْوَابِ الْجَنَّةِ، فَإِنْ شِئْتَ فَأَضِعْ ذَلِكَ الْبَابَ أَوِ احْفَظْهُ',
      englishText:
          'The parent is the middle (best) gate of Paradise; if you wish, lose that gate or guard it.',
      narratorAr: 'عن أبي الدرداء رضي الله عنه',
      narratorEn: 'Narrated by Abu ad-Darda (RA)',
      sourceAr: 'صحيح الترمذي',
      sourceEn: 'Jami at-Tirmidhi (Sahih)',
      benefitAr: 'بر الوالدين وطاعتهما بالمعروف من أيسر وأعظم أبواب دخول الجنة.',
      benefitEn: 'Serving and honoring parents is one of the highest gates to Paradise.',
    ),
  ];

  static HadithItem dailyHadith(DateTime now) {
    final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays;
    return all[dayOfYear % all.length];
  }

  static List<HadithItem> byCategory(HadithCategory category) {
    if (category == HadithCategory.all) return all;
    return all.where((h) => h.category == category).toList();
  }

  static List<HadithItem> search(String query, {HadithCategory category = HadithCategory.all}) {
    final pool = byCategory(category);
    final trimmed = query.trim();
    if (trimmed.isEmpty) return pool;
    final norm = ArabicUtils.normalizeArabic(trimmed);
    final lower = trimmed.toLowerCase();
    return pool.where((h) {
      return ArabicUtils.normalizeArabic(h.arabicText).contains(norm) ||
          ArabicUtils.normalizeArabic(h.titleAr).contains(norm) ||
          ArabicUtils.normalizeArabic(h.narratorAr).contains(norm) ||
          ArabicUtils.normalizeArabic(h.sourceAr).contains(norm) ||
          ArabicUtils.normalizeArabic(h.benefitAr).contains(norm) ||
          h.englishText.toLowerCase().contains(lower) ||
          h.titleEn.toLowerCase().contains(lower) ||
          h.sourceEn.toLowerCase().contains(lower);
    }).toList();
  }
}
