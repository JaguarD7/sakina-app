import '../../core/utils/arabic_utils.dart';

class AllahName {
  final int number;
  final String arabic;
  final String transliteration;
  final String meaningAr;
  final String meaningEn;
  final String duaAr;

  const AllahName({
    required this.number,
    required this.arabic,
    required this.transliteration,
    required this.meaningAr,
    required this.meaningEn,
    required this.duaAr,
  });
}

/// Complete collection of the 99 Names of Allah (أسماء الله الحسنى).
class NamesOfAllahRepository {
  NamesOfAllahRepository._();

  static const List<AllahName> all = [
    AllahName(number: 1, arabic: 'اللَّهُ', transliteration: 'Allah', meaningAr: 'العلم على الذات الإلهية الواجب الوجود المستحق لجميع المحامد.', meaningEn: 'The One True God, worthy of all praise.', duaAr: 'اللَّهُمَّ إِنِّي أَسْأَلُكَ حُبَّكَ وَحُبَّ مَنْ يُحِبُّكَ'),
    AllahName(number: 2, arabic: 'الرَّحْمَٰنُ', transliteration: 'Ar-Rahman', meaningAr: 'ذو الرحمة الواسعة التي شملت جميع الخلائق.', meaningEn: 'The Most Merciful to all creation.', duaAr: 'يَا رَحْمَٰنُ ارْحَمْنِي بِرَحْمَتِكَ الَّتِي وَسِعَتْ كُلَّ شَيْءٍ'),
    AllahName(number: 3, arabic: 'الرَّحِيمُ', transliteration: 'Ar-Raheem', meaningAr: 'ذو الرحمة الخاصة الواصلة للمؤمنين.', meaningEn: 'The Especially Merciful to the believers.', duaAr: 'يَا رَحِيمُ تَغَمَّدْنِي بِفَضْلِكَ وَرَحْمَتِكَ'),
    AllahName(number: 4, arabic: 'الْمَلِكُ', transliteration: 'Al-Malik', meaningAr: 'المالك لكل شيء والمتصرف فيه بلا منازع.', meaningEn: 'The Absolute Sovereign and King.', duaAr: 'يَا مَلِكُ أَصْلِحْ لِي شَأْنِي كُلَّهُ'),
    AllahName(number: 5, arabic: 'الْقُدُّوسُ', transliteration: 'Al-Quddoos', meaningAr: 'المنزّه عن كل نقص وعيب.', meaningEn: 'The Most Holy, free from any imperfection.', duaAr: 'يَا قُدُّوسُ طَهِّرْ قَلْبِي وَسَرِيرَتِي'),
    AllahName(number: 6, arabic: 'السَّلَامُ', transliteration: 'As-Salam', meaningAr: 'السالم من كل عيب وواهب السلام والأمان.', meaningEn: 'The Source of Peace and Safety.', duaAr: 'اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ، تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ'),
    AllahName(number: 7, arabic: 'الْمُؤْمِنُ', transliteration: 'Al-Mu\'min', meaningAr: 'الذي يهب الأمن لعباده ويصدق وعده.', meaningEn: 'The Granter of Security and Faith.', duaAr: 'يَا مُؤْمِنُ آمِنْ رَوْعَاتِي وَثَبِّتْ إِيمَانِي'),
    AllahName(number: 8, arabic: 'الْمُهَيْمِنُ', transliteration: 'Al-Muhaymin', meaningAr: 'الرقيب الحافظ الشاهد على كل شيء.', meaningEn: 'The Guardian and Overseer.', duaAr: 'يَا مُهَيْمِنُ احْفَظْنِي وَأَهْلِي بِحِفْظِكَ'),
    AllahName(number: 9, arabic: 'الْعَزِيزُ', transliteration: 'Al-Azeez', meaningAr: 'القوي الغالب الذي لا يُغلب.', meaningEn: 'The Almighty, the Invincible.', duaAr: 'يَا عَزِيزُ أَعِزَّنِي بِطَاعَتِكَ'),
    AllahName(number: 10, arabic: 'الْجَبَّارُ', transliteration: 'Al-Jabbar', meaningAr: 'الذي يجبر القلوب الكسيرة ويقهر الجبابرة.', meaningEn: 'The Restorer and Compeller.', duaAr: 'يَا جَبَّارُ اجْبُرْ كَسْرِي وَأَصْلِحْ حَالِي'),
    AllahName(number: 11, arabic: 'الْمُتَكَبِّرُ', transliteration: 'Al-Mutakabbir', meaningAr: 'المتعالي عن صفات المخلوقين ونقائصهم.', meaningEn: 'The Supreme, Possessor of Greatness.', duaAr: 'يَا مُتَكَبِّرُ ارزُقْنِي التَّوَاضُعَ وَالْخُشُوعَ'),
    AllahName(number: 12, arabic: 'الْخَالِقُ', transliteration: 'Al-Khaliq', meaningAr: 'موجد الأشياء من العدم على غير مثال سابق.', meaningEn: 'The Creator of all things.', duaAr: 'يَا خَالِقُ اهْدِنِي لِمَا خَلَقْتَنِي لَهُ'),
    AllahName(number: 13, arabic: 'الْبَارِئُ', transliteration: 'Al-Bari\'', meaningAr: 'موجد الخلق مميزاً بعضه عن بعض بقدرته.', meaningEn: 'The Originator who brings into existence.', duaAr: 'يَا بَارِئُ أَبْرِئْنِي مِنَ الْأَسْقَامِ وَالْهُمُومِ'),
    AllahName(number: 14, arabic: 'الْمُصَوِّرُ', transliteration: 'Al-Musawwir', meaningAr: 'الذي أعطى كل مخلوق صورته الخاصة بحكمة.', meaningEn: 'The Fashioner of all forms.', duaAr: 'اللَّهُمَّ كَمَا أَحْسَنْتَ خَلْقِي فَأَحْسِنْ خُلُقِي'),
    AllahName(number: 15, arabic: 'الْغَفَّارُ', transliteration: 'Al-Ghaffar', meaningAr: 'الذي يغفر الذنوب مراراً وتكراراً ويسترها.', meaningEn: 'The Ever-Forgiving.', duaAr: 'يَا غَفَّارُ اغْفِرْ لِي ذُنُوبِي وَاسْتُرْ عُيُوبِي'),
    AllahName(number: 16, arabic: 'الْقَهَّارُ', transliteration: 'Al-Qahhar', meaningAr: 'الذي خضع له كل شيء ودانت له الخلائق.', meaningEn: 'The All-Prevailing, the Subduer.', duaAr: 'يَا قَهَّارُ اكْفِنِي شَرَّ نَفْسِي وَالْأَعْدَاءِ'),
    AllahName(number: 17, arabic: 'الْوَهَّابُ', transliteration: 'Al-Wahhab', meaningAr: 'كثير العطاء بلا عوض ولا منّة.', meaningEn: 'The Supreme Bestower.', duaAr: 'رَبَّنَا هَبْ لَنَا مِنْ لَدُنْكَ رَحْمَةً إِنَّكَ أَنْتَ الْوَهَّابُ'),
    AllahName(number: 18, arabic: 'الرَّزَّاقُ', transliteration: 'Ar-Razzaq', meaningAr: 'المتكفّل بأرزاق جميع المخلوقات.', meaningEn: 'The Ultimate Provider.', duaAr: 'يَا رَزَّاقُ ارْزُقْنِي رِزْقًا حَلَالًا طَيِّبًا وَاسِعًا'),
    AllahName(number: 19, arabic: 'الْفَتَّاحُ', transliteration: 'Al-Fattah', meaningAr: 'الذي يفتح أبواب الخير والرحمة والفرج.', meaningEn: 'The Opener of relief and victory.', duaAr: 'يَا فَتَّاحُ افْتَحْ لِي أَبْوَابَ الْخَيْرِ وَالتَّوْفِيقِ'),
    AllahName(number: 20, arabic: 'الْعَلِيمُ', transliteration: 'Al-Aleem', meaningAr: 'الذي أحاط علمه بكل شيء ظاهراً وباطناً.', meaningEn: 'The All-Knowing.', duaAr: 'يَا عَلِيمُ عَلِّمْنِي مَا يَنْفَعُنِي'),
    AllahName(number: 21, arabic: 'الْقَابِضُ', transliteration: 'Al-Qabid', meaningAr: 'الذي يقبض الرزق أو الروح بحكمته وعدله.', meaningEn: 'The Withholder by His wisdom.', duaAr: 'يَا قَابِضُ يَا بَاسِطُ بَارِكْ لِي فِيمَا قَسَمْتَ لِي'),
    AllahName(number: 22, arabic: 'الْبَاسِطُ', transliteration: 'Al-Basit', meaningAr: 'الذي يوسّع الرزق والرحمة ويشرح الصدور.', meaningEn: 'The Expander of mercy and provision.', duaAr: 'يَا بَاسِطُ ابْسُطْ عَلَيَّ مِنْ فَضْلِكَ وَرِضَاكَ'),
    AllahName(number: 23, arabic: 'الْخَافِضُ', transliteration: 'Al-Khafid', meaningAr: 'الذي يضع من يشاء من أهل الكبر والطغيان.', meaningEn: 'The Abaser of arrogance.', duaAr: 'يَا خَافِضُ يَا رَافِعُ أَعْلِ شَأْنِي بِطَاعَتِكَ'),
    AllahName(number: 24, arabic: 'الرَّافِعُ', transliteration: 'Ar-Rafi\'', meaningAr: 'الذي يرفع المؤمنين بالعلم والإيمان.', meaningEn: 'The Exalter of the righteous.', duaAr: 'يَا رَافِعُ ارْفَعْ دَرَجَتِي فِي الدُّنْيَا وَالْآخِرَةِ'),
    AllahName(number: 25, arabic: 'الْمُعِزُّ', transliteration: 'Al-Mu\'izz', meaningAr: 'الذي يهب العزة لمن يشاء بطاعته.', meaningEn: 'The Bestower of Honor.', duaAr: 'يَا مُعِزُّ أَعِزَّ الْإِسْلَامَ وَالْمُسْلِمِينَ'),
    AllahName(number: 26, arabic: 'الْمُذِلُّ', transliteration: 'Al-Mudhill', meaningAr: 'الذي يذل من يشاء بعدله وحكمته.', meaningEn: 'The Humiliator of tyrants.', duaAr: 'اللَّهُمَّ لَا تَذِلَّنِي بَعْدَ إِذْ هَدَيْتَنِي'),
    AllahName(number: 27, arabic: 'السَّمِيعُ', transliteration: 'As-Samee\'', meaningAr: 'الذي يسمع جميع الأصوات والنجوى.', meaningEn: 'The All-Hearing.', duaAr: 'رَبَّنَا تَقَبَّلْ مِنَّا إِنَّكَ أَنْتَ السَّمِيعُ الْعَلِيمُ'),
    AllahName(number: 28, arabic: 'الْبَصِيرُ', transliteration: 'Al-Baseer', meaningAr: 'الذي يرى كل شيء وإن دقّ وخفي.', meaningEn: 'The All-Seeing.', duaAr: 'يَا بَصِيرُ بَصِّرْنِي بِالْحَقِّ وَالْهُدَى'),
    AllahName(number: 29, arabic: 'الْحَكَمُ', transliteration: 'Al-Hakam', meaningAr: 'الحاكم العدل الذي لا يُرَدّ قضاؤه.', meaningEn: 'The Supreme Judge.', duaAr: 'يَا حَكَمُ احْكُمْ بَيْنَنَا بِالْحَقِّ'),
    AllahName(number: 30, arabic: 'الْعَدْلُ', transliteration: 'Al-Adl', meaningAr: 'المنزّه عن الظلم، يضع كل شيء في موضعه.', meaningEn: 'The Utterly Just.', duaAr: 'يَا عَدْلُ اجْعَلْنِي مِنَ الْمُقْسِطِينَ'),
    AllahName(number: 31, arabic: 'اللَّطِيفُ', transliteration: 'Al-Lateef', meaningAr: 'الرفيق بعباده، يوصل إليهم الخير بلطف.', meaningEn: 'The Subtle and Most Gentle.', duaAr: 'يَا لَطِيفُ الْطُفْ بِي فِي قَدَرِكَ وَقَضَائِكَ'),
    AllahName(number: 32, arabic: 'الْخَبِيرُ', transliteration: 'Al-Khabeer', meaningAr: 'المطّلع على بواطن الأمور وخفاياها.', meaningEn: 'The All-Aware.', duaAr: 'يَا خَبِيرُ اخْتَرْ لِي الْخَيْرَ حَيْثُ كَانَ'),
    AllahName(number: 33, arabic: 'الْحَلِيمُ', transliteration: 'Al-Haleem', meaningAr: 'الذي لا يعاجل العصاة بالعقوبة رحمة بهم.', meaningEn: 'The Most Forbearing.', duaAr: 'لَا إِلَٰهَ إِلَّا اللَّهُ الْعَظِيمُ الْحَلِيمُ'),
    AllahName(number: 34, arabic: 'الْعَظِيمُ', transliteration: 'Al-Azeem', meaningAr: 'البالغ غاية العظمة والجلال في ذاته وصفاته.', meaningEn: 'The Magnificent.', duaAr: 'سُبْحَانَ اللَّهِ الْعَظِيمِ وَبِحَمْدِهِ'),
    AllahName(number: 35, arabic: 'الْغَفُورُ', transliteration: 'Al-Ghafoor', meaningAr: 'كثير المغفرة والصفح عن عباده التائبين.', meaningEn: 'The Much-Forgiving.', duaAr: 'يَا غَفُورُ اغْفِرْ لِي مَا قَدَّمْتُ وَمَا أَخَّرْتُ'),
    AllahName(number: 36, arabic: 'الشَّكُورُ', transliteration: 'Ash-Shakoor', meaningAr: 'الذي يشكر العمل القليل ويجزي عليه بالكثير.', meaningEn: 'The Most Appreciative.', duaAr: 'يَا شَكُورُ اجْعَلْ قَلِيْلَ عَمَلِي كَثِيراً مَقْبُولاً'),
    AllahName(number: 37, arabic: 'الْعَلِيُّ', transliteration: 'Al-Aliyy', meaningAr: 'الرفيع القدر والعالي بذاته وقهره فوق خلقه.', meaningEn: 'The Most High.', duaAr: 'يَا عَلِيُّ عَلِّ هِمَّتِي لِطَاعَتِكَ'),
    AllahName(number: 38, arabic: 'الْكَبِيرُ', transliteration: 'Al-Kabeer', meaningAr: 'العظيم الجليل الذي كل شيء دونه صغير.', meaningEn: 'The Most Great.', duaAr: 'اللَّهُ أَكْبَرُ كَبِيرًا وَالْحَمْدُ لِلَّهِ كَثِيرًا'),
    AllahName(number: 39, arabic: 'الْحَفِيظُ', transliteration: 'Al-Hafeez', meaningAr: 'الذي يحفظ الكون والعباد وأعمالهم.', meaningEn: 'The Preserver.', duaAr: 'فَاللَّهُ خَيْرٌ حَافِظًا وَهُوَ أَرْحَمُ الرَّاحِمِينَ'),
    AllahName(number: 40, arabic: 'الْمُقِيتُ', transliteration: 'Al-Muqeet', meaningAr: 'الموصل لكل مخلوق قوته وحفظه.', meaningEn: 'The Sustainer.', duaAr: 'يَا مُقِيتُ أَغْنِنِي بِحَلَالِكَ عَنْ حَرَامِكَ'),
    AllahName(number: 41, arabic: 'الْحَسِيبُ', transliteration: 'Al-Haseeb', meaningAr: 'الكافي لعباده والمحاسب لهم بعدله.', meaningEn: 'The Reckoner and Sufficient One.', duaAr: 'حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ'),
    AllahName(number: 42, arabic: 'الْجَلِيلُ', transliteration: 'Al-Jaleel', meaningAr: 'المتصف بصفات الجلال والكمال والكبرياء.', meaningEn: 'The Majestic.', duaAr: 'يَا ذَا الْجَلَالِ وَالْإِكْرَامِ أَكْرِمْنِي بِرِضَاكَ'),
    AllahName(number: 43, arabic: 'الْكَرِيمُ', transliteration: 'Al-Kareem', meaningAr: 'الجواد الذي يعطي قبل السؤال وأكثر مما يُرجى.', meaningEn: 'The Most Generous.', duaAr: 'يَا كَرِيمُ أَكْرِمْنِي بِجَنَّتِكَ وَعَفْوِكَ'),
    AllahName(number: 44, arabic: 'الرَّقِيبُ', transliteration: 'Ar-Raqeeb', meaningAr: 'المطّلع على جميع الأقوال والأفعال والخواطر.', meaningEn: 'The Ever-Watchful.', duaAr: 'يَا رَقِيبُ ارْزُقْنِي خَشْيَتَكَ فِي الْغَيْبِ وَالشَّهَادَةِ'),
    AllahName(number: 45, arabic: 'الْمُجِيبُ', transliteration: 'Al-Mujeeb', meaningAr: 'الذي يجيب دعاء الداعين ويغيث المضطرين.', meaningEn: 'The Responsive One.', duaAr: 'يَا مُجِيبَ الدَّعَوَاتِ اسْتَجِبْ دُعَائِي'),
    AllahName(number: 46, arabic: 'الْوَاسِعُ', transliteration: 'Al-Wasi\'', meaningAr: 'واسع الرحمة والعلم والفضل والغنى.', meaningEn: 'The All-Encompassing.', duaAr: 'يَا وَاسِعُ وَسِّعْ عَلَيَّ رِزْقِي وَعَفْوَكَ'),
    AllahName(number: 47, arabic: 'الْحَكِيمُ', transliteration: 'Al-Hakeem', meaningAr: 'الذي أحكم كل شيء ووضعه في موضعه الأتم.', meaningEn: 'The All-Wise.', duaAr: 'يَا حَكِيمُ ارْزُقْنِي الْحِكْمَةَ وَالسَّدَادَ'),
    AllahName(number: 48, arabic: 'الْوَدُودُ', transliteration: 'Al-Wadood', meaningAr: 'المحب لعباده الصالحين والمحبوب في قلوبهم.', meaningEn: 'The Most Loving.', duaAr: 'يَا وَدُودُ اجْعَلْ لِي وُدًّا فِي السَّمَاءِ وَالْأَرْضِ'),
    AllahName(number: 49, arabic: 'الْمَجِيدُ', transliteration: 'Al-Majeed', meaningAr: 'الكريم العظيم الشأن والكثير الإحسان.', meaningEn: 'The All-Glorious.', duaAr: 'يَا مَجِيدُ بَارِكْ لِي فِي أَهْلِي وَمَالِي'),
    AllahName(number: 50, arabic: 'الْبَاعِثُ', transliteration: 'Al-Ba\'ith', meaningAr: 'الذي يبعث الموتى يوم القيامة ويحيي القلوب.', meaningEn: 'The Resurrector.', duaAr: 'يَا بَاعِثُ أَحْيِ قَلْبِي بِذِكْرِكَ'),
    AllahName(number: 51, arabic: 'الشَّهِيدُ', transliteration: 'Ash-Shaheed', meaningAr: 'الحاضر المطّلع على كل شيء لا يغيب عنه مثقال ذرة.', meaningEn: 'The Universal Witness.', duaAr: 'يَا شَهِيدُ اجْعَلْنِي مِنَ الصَّادِقِينَ'),
    AllahName(number: 52, arabic: 'الْحَقُّ', transliteration: 'Al-Haqq', meaningAr: 'الثابت الموجود حقاً وكل ما سواه زائل.', meaningEn: 'The Absolute Truth.', duaAr: 'اللَّهُمَّ أَرِنِي الْحَقَّ حَقًّا وَارْزُقْنِي اتِّبَاعَهُ'),
    AllahName(number: 53, arabic: 'الْوَكِيلُ', transliteration: 'Al-Wakeel', meaningAr: 'الكفيل بأمور من توكّل عليه.', meaningEn: 'The Ultimate Trustee.', duaAr: 'حَسْبِيَ اللَّهُ وَنِعْمَ الْوَكِيلُ'),
    AllahName(number: 54, arabic: 'الْقَوِيُّ', transliteration: 'Al-Qawiyy', meaningAr: 'تام القدرة والقوة لا يعجزه شيء.', meaningEn: 'The All-Strong.', duaAr: 'يَا قَوِيُّ أَعِنِّي وَقَوِّنِي عَلَى طَاعَتِكَ'),
    AllahName(number: 55, arabic: 'الْمَتِينُ', transliteration: 'Al-Mateen', meaningAr: 'شديد القوة والقدرة لا يلحقه ضعف.', meaningEn: 'The Firm and Steadfast.', duaAr: 'يَا مَتِينُ ثَبِّتْ قَدَمِي عَلَى صِرَاطِكَ'),
    AllahName(number: 56, arabic: 'الْوَلِيُّ', transliteration: 'Al-Waliyy', meaningAr: 'الناصر والمتولي لأمور عباده المؤمنين.', meaningEn: 'The Protecting Friend.', duaAr: 'يَا وَلِيُّ تَوَلَّنِي فِيمَنْ تَوَلَّيْتَ'),
    AllahName(number: 57, arabic: 'الْحَمِيدُ', transliteration: 'Al-Hameed', meaningAr: 'المستحق للحمد والثناء في كل حال.', meaningEn: 'The Praiseworthy.', duaAr: 'اللَّهُمَّ لَكَ الْحَمْدُ حَتَّى تَرْضَى'),
    AllahName(number: 58, arabic: 'الْمُحْصِي', transliteration: 'Al-Muhsi', meaningAr: 'الذي أحصى كل شيء عدداً وعلماً.', meaningEn: 'The All-Enumerating.', duaAr: 'يَا مُحْصِي أَصْلِحْ لِي أَعْمَالِي وَخَاتِمَتِي'),
    AllahName(number: 59, arabic: 'الْمُبْدِئُ', transliteration: 'Al-Mubdi\'', meaningAr: 'الذي أنشأ الخلق وبدأه من العدم.', meaningEn: 'The Originator.', duaAr: 'يَا مُبْدِئُ يَسِّرْ لِي أَمْرِي كُلَّهُ'),
    AllahName(number: 60, arabic: 'الْمُعِيدُ', transliteration: 'Al-Mu\'eed', meaningAr: 'الذي يعيد الخلق بعد الفناء للحساب.', meaningEn: 'The Restorer.', duaAr: 'يَا مُعِيدُ أَعِدْ عَلَيْنَا الْأَمْنَ وَالْعَافِيَةَ'),
    AllahName(number: 61, arabic: 'الْمُحْيِي', transliteration: 'Al-Muhyi', meaningAr: 'واهب الحياة للأجساد وللقلوب بالإيمان.', meaningEn: 'The Giver of Life.', duaAr: 'يَا مُحْيِي أَحْيِ قَلْبِي بِنُورِ الْقُرْآنِ'),
    AllahName(number: 62, arabic: 'الْمُمِيتُ', transliteration: 'Al-Mumeet', meaningAr: 'الذي يقدّر الموت على كل حي بحكمته.', meaningEn: 'The Bringer of Death.', duaAr: 'اللَّهُمَّ أَحْسِنْ خَاتِمَتَنَا وَتَوَفَّنَا مُسْلِمِينَ'),
    AllahName(number: 63, arabic: 'الْحَيُّ', transliteration: 'Al-Hayy', meaningAr: 'ذو الحياة الكاملة الأزلية الأبدية التي لا يلحقها فناء.', meaningEn: 'The Ever-Living.', duaAr: 'يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ'),
    AllahName(number: 64, arabic: 'الْقَيُّومُ', transliteration: 'Al-Qayyoom', meaningAr: 'القائم بنفسه والمقيم لجميع خلقه.', meaningEn: 'The Self-Sustaining.', duaAr: 'يَا حَيُّ يَا قَيُّومُ أَصْلِحْ لِي شَأْنِي كُلَّهُ'),
    AllahName(number: 65, arabic: 'الْوَاجِدُ', transliteration: 'Al-Wajid', meaningAr: 'الغني التام الذي لا يعوزه شيء.', meaningEn: 'The Finder, the Rich.', duaAr: 'يَا وَاجِدُ أَغْنِنِي بِفَضْلِكَ عَمَّنْ سِوَاكَ'),
    AllahName(number: 66, arabic: 'الْمَاجِدُ', transliteration: 'Al-Majid', meaningAr: 'العظيم الشريف الواسع الكرم.', meaningEn: 'The Illustrious and Noble.', duaAr: 'يَا مَاجِدُ اشْمَلْنِي بِجُودِكَ وَكَرَمِكَ'),
    AllahName(number: 67, arabic: 'الْوَاحِدُ', transliteration: 'Al-Wahid', meaningAr: 'المتفرّد في ذاته وصفاته وأفعاله.', meaningEn: 'The One and Only.', duaAr: 'لَا إِلَٰهَ إِلَّا اللَّهُ الْوَاحِدُ الْقَهَّارُ'),
    AllahName(number: 68, arabic: 'الْأَحَدُ', transliteration: 'Al-Ahad', meaningAr: 'الفرد الذي لا شريك له ولا مثيل ولا كفؤ.', meaningEn: 'The Unique, Indivisible One.', duaAr: 'قُلْ هُوَ اللَّهُ أَحَدٌ، ارْزُقْنِي الْإِخْلَاصَ'),
    AllahName(number: 69, arabic: 'الصَّمَدُ', transliteration: 'As-Samad', meaningAr: 'السيد الذي تُقصد إليه جميع الحوائج.', meaningEn: 'The Eternal Refuge.', duaAr: 'يَا صَمَدُ اقْضِ حَاجَتِي وَفَرِّجْ هَمِّي'),
    AllahName(number: 70, arabic: 'الْقَادِرُ', transliteration: 'Al-Qadir', meaningAr: 'الذي يقدر على كل شيء ولا يعجزه أمر.', meaningEn: 'The Omnipotent.', duaAr: 'يَا قَادِرُ قَدِّرْ لِيَ الْخَيْرَ وَيَسِّرْهُ'),
    AllahName(number: 71, arabic: 'الْمُقْتَدِرُ', transliteration: 'Al-Muqtadir', meaningAr: 'تام القدرة البالغ أمره في كل شيء.', meaningEn: 'The All-Powerful.', duaAr: 'يَا مُقْتَدِرُ انْصُرْ كُلَّ مَظْلُومٍ'),
    AllahName(number: 72, arabic: 'الْمُقَدِّمُ', transliteration: 'Al-Muqaddim', meaningAr: 'الذي يقدّم ما يشاء بحكمته.', meaningEn: 'The Expediter.', duaAr: 'يَا مُقَدِّمُ قَدِّمْنِي لِلْخَيْرِ وَالطَّاعَةِ'),
    AllahName(number: 73, arabic: 'الْمُؤَخِّرُ', transliteration: 'Al-Mu\'akhkhir', meaningAr: 'الذي يؤخّر ما يشاء بحكمته وعدله.', meaningEn: 'The Delayer.', duaAr: 'يَا مُؤَخِّرُ أَخِّرْنِي عَنِ الشَّرِّ وَالْمَعَاصِي'),
    AllahName(number: 74, arabic: 'الْأَوَّلُ', transliteration: 'Al-Awwal', meaningAr: 'الذي ليس قبله شيء.', meaningEn: 'The First, with no beginning.', duaAr: 'اللَّهُمَّ أَنْتَ الْأَوَّلُ فَلَيْسَ قَبْلَكَ شَيْءٌ'),
    AllahName(number: 75, arabic: 'الْآخِرُ', transliteration: 'Al-Akhir', meaningAr: 'الذي ليس بعده شيء.', meaningEn: 'The Last, with no end.', duaAr: 'اللَّهُمَّ أَنْتَ الْآخِرُ فَلَيْسَ بَعْدَكَ شَيْءٌ'),
    AllahName(number: 76, arabic: 'الظَّاهِرُ', transliteration: 'Az-Zahir', meaningAr: 'العالي الذي ليس فوقه شيء.', meaningEn: 'The Manifest, above all.', duaAr: 'اللَّهُمَّ أَنْتَ الظَّاهِرُ فَلَيْسَ فَوْقَكَ شَيْءٌ'),
    AllahName(number: 77, arabic: 'الْبَاطِنُ', transliteration: 'Al-Batin', meaningAr: 'القريب الذي ليس دونه شيء، عالم السرائر.', meaningEn: 'The Hidden, closest of all.', duaAr: 'اللَّهُمَّ أَنْتَ الْبَاطِنُ فَلَيْسَ دُونَكَ شَيْءٌ'),
    AllahName(number: 78, arabic: 'الْوَالِي', transliteration: 'Al-Wali', meaningAr: 'المالك المدبّر لجميع شؤون الخلق.', meaningEn: 'The Governor of all affairs.', duaAr: 'يَا وَالِي دَبِّرْ لِي أَمْرِي فَلَا أُحْسِنُ التَّدْبِيرَ'),
    AllahName(number: 79, arabic: 'الْمُتَعَالِي', transliteration: 'Al-Muta\'ali', meaningAr: 'المتنزّه عن صفات المخلوقين في علوّ مطلق.', meaningEn: 'The Most Exalted.', duaAr: 'يَا مُتَعَالِي ارْزُقْنِي الْقَبُولَ وَالتَّوْفِيقَ'),
    AllahName(number: 80, arabic: 'الْبَرُّ', transliteration: 'Al-Barr', meaningAr: 'كثير الإحسان واللطف والرفق بعباده.', meaningEn: 'The Source of All Goodness.', duaAr: 'إِنَّهُ هُوَ الْبَرُّ الرَّحِيمُ، فَبَارِكْ لِي'),
    AllahName(number: 81, arabic: 'التَّوَّابُ', transliteration: 'At-Tawwab', meaningAr: 'الذي يوفق عباده للتوبة ويقبلها منهم.', meaningEn: 'The Accepter of Repentance.', duaAr: 'رَبَّنَا تُبْ عَلَيْنَا إِنَّكَ أَنْتَ التَّوَّابُ الرَّحِيمُ'),
    AllahName(number: 82, arabic: 'الْمُنْتَقِمُ', transliteration: 'Al-Muntaqim', meaningAr: 'المعاقب لأهل الظلم والعتوّ بعدله.', meaningEn: 'The Avenger by justice.', duaAr: 'اللَّهُمَّ أَجِرْنَا مِنْ عَذَابِكَ وَغَضَبِكَ'),
    AllahName(number: 83, arabic: 'الْعَفُوُّ', transliteration: 'Al-Afuww', meaningAr: 'الذي يمحو السيئات ويتجاوز عن الذنوب.', meaningEn: 'The Pardoner who erases sins.', duaAr: 'اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي'),
    AllahName(number: 84, arabic: 'الرَّؤُوفُ', transliteration: 'Ar-Ra\'oof', meaningAr: 'شديد الرحمة واللطف والرأفة بخلقه.', meaningEn: 'The Most Compassionate.', duaAr: 'يَا رَؤُوفُ ارْأَفْ بِحَالِي وَيَسِّرْ أَمْرِي'),
    AllahName(number: 85, arabic: 'مَالِكُ الْمُلْكِ', transliteration: 'Malik-ul-Mulk', meaningAr: 'مالك جميع الملك يتصرف فيه كما يشاء.', meaningEn: 'Owner of All Sovereignty.', duaAr: 'قُلِ اللَّهُمَّ مَالِكَ الْمُلْكِ تُؤْتِي الْمُلْكَ مَنْ تَشَاءُ'),
    AllahName(number: 86, arabic: 'ذُو الْجَلَالِ وَالْإِكْرَامِ', transliteration: 'Dhul-Jalali wal-Ikram', meaningAr: 'صاحب العظمة والكمال والجود والإحسان.', meaningEn: 'Lord of Majesty and Generosity.', duaAr: 'يَا ذَا الْجَلَالِ وَالْإِكْرَامِ ارْزُقْنِي رِضَاكَ'),
    AllahName(number: 87, arabic: 'الْمُقْسِطُ', transliteration: 'Al-Muqsit', meaningAr: 'العادل في حكمه والمنصف للمظلومين.', meaningEn: 'The Equitable.', duaAr: 'يَا مُقْسِطُ اجْعَلْنِي مِنَ الْعَادِلِينَ'),
    AllahName(number: 88, arabic: 'الْجَامِعُ', transliteration: 'Al-Jami\'', meaningAr: 'الذي يجمع الخلائق ليوم لا ريب فيه ويؤلّف القلوب.', meaningEn: 'The Gatherer.', duaAr: 'يَا جَامِعُ اجْمَعْنِي بِمَنْ أُحِبُّ فِي الْجَنَّةِ'),
    AllahName(number: 89, arabic: 'الْغَنِيُّ', transliteration: 'Al-Ghaniyy', meaningAr: 'المستغني بذاته عن جميع المخلوقات.', meaningEn: 'The Self-Sufficient.', duaAr: 'يَا غَنِيُّ أَغْنِنِي بِطَاعَتِكَ وَحَلَالِكَ'),
    AllahName(number: 90, arabic: 'الْمُغْنِي', transliteration: 'Al-Mughni', meaningAr: 'الذي يغني من يشاء من عباده بفضله.', meaningEn: 'The Enricher.', duaAr: 'يَا مُغْنِي أَغْنِنِي بِفَضْلِكَ وَكَرَمِكَ'),
    AllahName(number: 91, arabic: 'الْمَانِعُ', transliteration: 'Al-Mani\'', meaningAr: 'الذي يمنع الضرّ ويحول دون ما لا خير فيه.', meaningEn: 'The Preventer of harm.', duaAr: 'اللَّهُمَّ لَا مَانِعَ لِمَا أَعْطَيْتَ وَلَا مُعْطِيَ لِمَا مَنَعْتَ'),
    AllahName(number: 92, arabic: 'الضَّارُّ', transliteration: 'Ad-Darr', meaningAr: 'المقدّر للضرر ابتلاءً أو عدلاً بحكمته.', meaningEn: 'The Distresser by wisdom.', duaAr: 'اللَّهُمَّ اصْرِفْ عَنَّا السُّوءَ وَالضُّرَّ'),
    AllahName(number: 93, arabic: 'النَّافِعُ', transliteration: 'An-Nafi\'', meaningAr: 'المقدّر للخير والنفع لعباده.', meaningEn: 'The Propitious, Granter of Benefit.', duaAr: 'اللَّهُمَّ انْفَعْنِي بِمَا عَلَّمْتَنِي'),
    AllahName(number: 94, arabic: 'النُّورُ', transliteration: 'An-Noor', meaningAr: 'منوّر السماوات والأرض والقلوب بالهداية.', meaningEn: 'The Light.', duaAr: 'اللَّهُمَّ اجْعَلْ فِي قَلْبِي نُورًا وَفِي بَصَرِي نُورًا'),
    AllahName(number: 95, arabic: 'الْهَادِي', transliteration: 'Al-Hadi', meaningAr: 'الذي يهدي عباده إلى الحق والصراط المستقيم.', meaningEn: 'The Guide.', duaAr: 'يَا هَادِي اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ'),
    AllahName(number: 96, arabic: 'الْبَدِيعُ', transliteration: 'Al-Badee\'', meaningAr: 'خالق السماوات والأرض على غير مثال سابق.', meaningEn: 'The Incomparable Originator.', duaAr: 'يَا بَدِيعَ السَّمَاوَاتِ وَالْأَرْضِ اجْعَلْ لِي فَرَجًا'),
    AllahName(number: 97, arabic: 'الْبَاقِي', transliteration: 'Al-Baqi', meaningAr: 'الدائم الوجود الذي لا يفنى ولا يزول.', meaningEn: 'The Everlasting.', duaAr: 'يَا بَاقِي أَبْقِ عَلَيْنَا نِعْمَةَ الْإِسْلَامِ'),
    AllahName(number: 98, arabic: 'الْوَارِثُ', transliteration: 'Al-Warith', meaningAr: 'الباقي بعد فناء جميع الخلائق.', meaningEn: 'The Ultimate Inheritor.', duaAr: 'رَبِّ لَا تَذَرْنِي فَرْدًا وَأَنْتَ خَيْرُ الْوَارِثِينَ'),
    AllahName(number: 99, arabic: 'الصَّبُورُ', transliteration: 'As-Saboor', meaningAr: 'الذي لا يعاجل العصاة بالعقوبة ويمهلهم بحلم.', meaningEn: 'The Most Patient.', duaAr: 'يَا صَبُورُ ارْزُقْنِي الصَّبْرَ الْجَمِيلَ'),
  ];

  static List<AllahName> search(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return all;
    final norm = ArabicUtils.normalizeArabic(trimmed);
    final lower = trimmed.toLowerCase();
    return all.where((n) {
      return ArabicUtils.normalizeArabic(n.arabic).contains(norm) ||
          ArabicUtils.normalizeArabic(n.meaningAr).contains(norm) ||
          n.transliteration.toLowerCase().contains(lower) ||
          n.meaningEn.toLowerCase().contains(lower) ||
          n.number.toString() == trimmed;
    }).toList();
  }
}
