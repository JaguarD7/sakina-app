import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../data/models/quran_models.dart';
import '../../providers/quran_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/spiritual_provider.dart';
import '../spiritual/khatmah_screen.dart';
import '../spiritual/offline_quran_audio_screen.dart';
import 'qari_picker_screen.dart';
import 'surah_reader_screen.dart';

class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});

  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _openSurah(Surah surah, {int initialAyah = 1}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SurahReaderScreen(
          surah: surah,
          initialAyah: initialAyah,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final isAr = settings.isArabic;
    final isDark = settings.isDarkMode;
    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final mutedColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;
    final surfaceColor = isDark ? AppColors.nightCard : AppColors.softCardTint;
    final quran = context.watch<QuranProvider>();

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      isAr ? 'القرآن الكريم' : 'The Holy Quran',
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: titleColor,
                      ),
                    ),
                    const Spacer(),
                    DarkModeToggleButton(
                      isDark: isDark,
                      tooltip: isAr ? 'الوضع الليلي' : 'Dark Mode',
                      onToggle: settings.toggleDarkMode,
                    ),
                    const SizedBox(width: 6),
                    LanguageTogglePill(
                      isArabic: isAr,
                      onToggle: () async {
                        await settings.setLanguage(isAr ? 'en' : 'ar');
                        if (!context.mounted) return;
                        await context.read<QuranProvider>().syncDailyAyahWidget();
                      },
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.softGoldTint,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        isAr ? 'حفص' : 'Hafs',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: titleColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Search bar with live Arabic auto-suggest
                TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _query = v.trim()),
                  textInputAction: TextInputAction.search,
                  style: TextStyle(
                    color: isDark ? AppColors.nightText : AppColors.darkCharcoal,
                  ),
                  decoration: InputDecoration(
                    hintText: isAr
                        ? 'ابحث عن سورة، جزء، أو آية...'
                        : 'Search Surah, Juz\', or Ayah...',
                    hintStyle: TextStyle(
                      color: mutedColor,
                      fontSize: 13.5,
                    ),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: titleColor,
                    ),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                            icon: Icon(
                              Icons.close_rounded,
                              color: mutedColor,
                              size: 20,
                            ),
                          )
                        : null,
                    filled: true,
                    fillColor: surfaceColor,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: const BorderSide(color: AppColors.goldHairline),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: const BorderSide(color: AppColors.goldHairline),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: const BorderSide(
                        color: AppColors.mutedChampagneGold,
                        width: 1.2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                if (_query.isEmpty) ...[
                  SakinaCard(
                    borderRadius: 16,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const QariPickerScreen(restartIfPlaying: true),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: AppColors.softGoldTint,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.record_voice_over_rounded,
                            size: 18,
                            color: titleColor,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isAr ? settings.qari.nameAr : settings.qari.nameEn,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: titleColor,
                                ),
                              ),
                              Text(
                                settings.qari.category.shortLabel(isArabic: isAr),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: mutedColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.goldLight.withValues(alpha: 0.16)
                                : AppColors.pastelSage.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.goldHairline,
                              width: 0.8,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                isAr ? 'تغيير' : 'Change',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: titleColor,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 15,
                                color: titleColor,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.goldHairline),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      indicatorSize: TabBarIndicatorSize.tab,
                      dividerColor: Colors.transparent,
                      indicator: BoxDecoration(
                        color: isDark
                            ? AppColors.goldLight
                            : AppColors.deepForestOlive,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      labelColor: isDark
                          ? AppColors.deepForestOliveDark
                          : AppColors.warmOffWhite,
                      unselectedLabelColor: mutedColor,
                      labelStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                      tabs: [
                        Tab(text: isAr ? 'السور' : 'Surahs'),
                        Tab(text: isAr ? 'الأجزاء' : 'Juz\''),
                        Tab(text: isAr ? 'المحفوظات' : 'Bookmarks'),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: quran.isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.mutedChampagneGold,
                    ),
                  )
                : quran.loadError != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(quran.loadError!, textAlign: TextAlign.center),
                        ),
                      )
                    : _query.isNotEmpty
                        ? _buildSearchResults(quran, isAr, isDark)
                        : TabBarView(
                            controller: _tabController,
                            children: [
                              _buildSurahsTab(quran.surahs, quran, isAr),
                              _buildJuzTab(quran, isAr, isDark),
                              _buildBookmarksTab(quran, isAr, isDark),
                            ],
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults(QuranProvider quran, bool isAr, bool isDark) {
    final surahs = quran.searchSurahs(_query);
    final juzList = quran.searchJuz(_query);
    final ayahs = quran.searchAyahs(_query);

    if (surahs.isEmpty && juzList.isEmpty && ayahs.isEmpty) {
      return Center(
        child: Text(
          isAr ? 'لا توجد نتائج مطابقة' : 'No matching results found',
          style: TextStyle(
            color: isDark ? AppColors.nightMuted : AppColors.mutedOlive,
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
      children: [
        if (surahs.isNotEmpty) ...[
          _SectionLabel(isAr ? 'السور' : 'Surahs'),
          const SizedBox(height: 8),
          ...surahs.take(8).map((s) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _SurahTile(
                  surah: s,
                  isAr: isAr,
                  onTap: () => _openSurah(s),
                ),
              )),
        ],
        if (juzList.isNotEmpty) ...[
          const SizedBox(height: 8),
          _SectionLabel(isAr ? 'الأجزاء' : 'Juz\''),
          const SizedBox(height: 8),
          ...juzList.take(5).map((j) {
            final surah = quran.surahByNumber(j.startSurah);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SakinaCard(
                padding: const EdgeInsets.all(14),
                onTap: surah == null
                    ? null
                    : () => _openSurah(surah, initialAyah: j.startAyah),
                child: Row(
                  children: [
                    _NumberBadge(number: j.number, isAr: isAr),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        isAr
                            ? 'الجزء ${ArabicUtils.formatInt(j.number)} — ${j.arabicName}'
                            : 'Juz\' ${j.number} — ${j.arabicName}',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? AppColors.nightText
                              : AppColors.deepForestOlive,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
        if (ayahs.isNotEmpty) ...[
          const SizedBox(height: 8),
          _SectionLabel(
            isAr
                ? 'الآيات (${ArabicUtils.formatInt(ayahs.length)})'
                : 'Ayahs (${ayahs.length})',
          ),
          const SizedBox(height: 8),
          ...ayahs.map((res) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SakinaCard(
                  padding: const EdgeInsets.all(14),
                  onTap: () => _openSurah(
                    res.surah,
                    initialAyah: res.ayah.numberInSurah,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        isAr
                            ? '${res.surah.cleanArabicName} • آية ${ArabicUtils.formatInt(res.ayah.numberInSurah)}'
                            : '${res.surah.englishName} • ${res.surah.number}:${res.ayah.numberInSurah}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.sandWarmGold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        res.ayah.text,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 19,
                          height: 1.8,
                          color: isDark
                              ? AppColors.nightText
                              : AppColors.darkCharcoal,
                        ),
                      ),
                    ],
                  ),
                ),
              )),
        ],
      ],
    );
  }

  Widget _buildSurahsTab(List<Surah> surahs, QuranProvider quran, bool isAr) {
    final lastSurah = quran.surahByNumber(quran.lastReadSurah);
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
      physics: const BouncingScrollPhysics(),
      itemCount: surahs.length + (lastSurah != null ? 1 : 0),
      itemBuilder: (context, index) {
        if (lastSurah != null && index == 0) {
          final lastPage = quran.pageForAyah(lastSurah.number, quran.lastReadAyah);
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              children: [
                SakinaCard(
                  gradient: AppColors.heroGradient,
                  showArabesque: true,
                  padding: const EdgeInsets.all(16),
              onTap: () => _openSurah(
                lastSurah,
                initialAyah: quran.lastReadAyah,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.menu_book_rounded,
                    color: AppColors.goldLight,
                    size: 30,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAr
                              ? 'المصحف الورقي (٦٠٤ صفحة) • متابعة القراءة'
                              : 'Paper Mushaf (604 pages) • Continue',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.whiteMuted.withValues(alpha: 0.80),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isAr
                              ? '${lastSurah.cleanArabicName} • صفحة ${ArabicUtils.formatInt(lastPage)}'
                              : '${lastSurah.englishName} • Page $lastPage',
                          style: const TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: AppColors.pureWhite,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: AppColors.goldLight,
                    size: 16,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Consumer<SpiritualProvider>(
                    builder: (context, spiritual, _) {
                      final plan = spiritual.khatmahPlan;
                      return SakinaCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        borderRadius: 15,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const KhatmahScreen(),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.bookmark_added_outlined,
                              size: 19,
                              color: AppColors.sandWarmGold,
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                isAr
                                    ? 'الختمة • ${ArabicUtils.formatInt(plan.progressPercent)}٪'
                                    : 'Khatmah • ${plan.progressPercent}%',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SakinaCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    borderRadius: 15,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const OfflineQuranAudioScreen(),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.download_for_offline_outlined,
                          size: 19,
                          color: AppColors.sandWarmGold,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            isAr
                                ? 'بدون نت (${ArabicUtils.formatInt(quran.downloadedSurahs.length)})'
                                : 'Offline (${quran.downloadedSurahs.length})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            ],
          ),
        );
      }

        final surah = surahs[index - (lastSurah != null ? 1 : 0)];
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _SurahTile(
            surah: surah,
            isAr: isAr,
            onTap: () => _openSurah(surah),
          ),
        );
      },
    );
  }

  Widget _buildJuzTab(QuranProvider quran, bool isAr, bool isDark) {
    final textColor = isDark ? AppColors.nightText : AppColors.deepForestOlive;
    final mutedColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
      physics: const BouncingScrollPhysics(),
      itemCount: JuzMeta.all.length,
      itemBuilder: (context, index) {
        final juz = JuzMeta.all[index];
        final startSurah = quran.surahByNumber(juz.startSurah);
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: SakinaCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            onTap: startSurah == null
                ? null
                : () => _openSurah(startSurah, initialAyah: juz.startAyah),
            child: Row(
              children: [
                _NumberBadge(number: juz.number, isAr: isAr),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isAr
                            ? 'الجزء ${ArabicUtils.formatInt(juz.number)}'
                            : 'Juz\' ${juz.number}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        startSurah == null
                            ? juz.arabicName
                            : isAr
                                ? 'يبدأ من ${startSurah.cleanArabicName} • آية ${ArabicUtils.formatInt(juz.startAyah)}'
                                : 'Starts at ${startSurah.englishName} • Ayah ${juz.startAyah}',
                        style: TextStyle(
                          fontSize: 12,
                          color: mutedColor,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  juz.arabicName,
                  style: const TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: AppColors.sandWarmGold,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBookmarksTab(QuranProvider quran, bool isAr, bool isDark) {
    final textColor = isDark ? AppColors.nightText : AppColors.deepForestOlive;
    final mutedColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;
    final bookmarks = quran.bookmarks;
    if (bookmarks.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.bookmark_border_rounded,
                size: 56,
                color: AppColors.sandWarmGold.withValues(alpha: 0.55),
              ),
              const SizedBox(height: 12),
              Text(
                isAr ? 'لا توجد آيات محفوظة بعد' : 'No bookmarks yet',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isAr
                    ? 'اضغط على أيقونة الحفظ بجانب أي آية للرجوع إليها سريعاً'
                    : 'Tap the bookmark icon on any Ayah to save it here.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: mutedColor,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
      itemCount: bookmarks.length,
      itemBuilder: (context, index) {
        final bm = bookmarks[index];
        final surah = quran.surahByNumber(bm.surahNumber);
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: SakinaCard(
            padding: const EdgeInsets.all(15),
            onTap: surah == null
                ? null
                : () => _openSurah(surah, initialAyah: bm.ayahNumber),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.bookmark_rounded,
                      size: 18,
                      color: AppColors.mutedChampagneGold,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isAr
                          ? '${bm.surahName} • آية ${ArabicUtils.formatInt(bm.ayahNumber)}'
                          : '${bm.surahName} • Ayah ${bm.ayahNumber}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                    const Spacer(),
                    if (surah != null)
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          final ayah = surah.ayahs[bm.ayahNumber - 1];
                          quran.toggleBookmark(surah, ayah);
                        },
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          size: 19,
                          color: mutedColor,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  bm.preview,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 19,
                    height: 1.8,
                    color: isDark ? AppColors.nightText : AppColors.darkCharcoal,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SurahTile extends StatelessWidget {
  final Surah surah;
  final bool isAr;
  final VoidCallback onTap;

  const _SurahTile({
    required this.surah,
    required this.isAr,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppColors.nightText : AppColors.deepForestOlive;
    final mutedColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;
    final quran = context.watch<QuranProvider>();
    final bookmarked = quran.isBookmarked(surah.number, 1);
    final isPlaying = quran.isSurahPlaying(surah.number);

    return Hero(
      tag: 'surah_${surah.number}',
      child: SakinaCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        borderRadius: 18,
        onTap: onTap,
        child: Row(
          children: [
            _NumberBadge(number: surah.number, isAr: isAr),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAr ? surah.cleanArabicName : surah.englishName,
                    style: TextStyle(
                      fontFamily: isAr ? 'Amiri' : 'Inter',
                      fontSize: isAr ? 20 : 15.5,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                  Text(
                    isAr
                        ? '${ArabicUtils.formatInt(surah.ayahs.length)} آية • ${surah.revelationLabel(isArabic: true)} • ص ${ArabicUtils.formatInt(surah.ayahs.first.page)}'
                        : '${surah.englishTranslation} • ${surah.ayahs.length} Ayahs • p. ${surah.ayahs.first.page}',
                    style: TextStyle(
                      fontSize: 12,
                      color: mutedColor,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: isAr ? 'استماع للسورة' : 'Play Surah',
              onPressed: () => quran.playSurah(surah),
              icon: Icon(
                isPlaying
                    ? Icons.pause_circle_filled_rounded
                    : Icons.volume_up_outlined,
                size: 20,
                color: isPlaying
                    ? AppColors.goldLight
                    : (isDark ? AppColors.sageLight : AppColors.calmSageGreen),
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: isAr ? 'حفظ علامة' : 'Bookmark',
              onPressed: () => quran.toggleBookmark(surah, surah.ayahs.first),
              icon: Icon(
                bookmarked
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
                size: 20,
                color: bookmarked ? AppColors.goldLight : mutedColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NumberBadge extends StatelessWidget {
  final int number;
  final bool isAr;

  const _NumberBadge({required this.number, required this.isAr});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: 44,
      height: 44,
      child: CustomPaint(
        painter: const IslamicStarBadgePainter(),
        child: Center(
          child: Text(
            ArabicUtils.formatInt(number, arabic: isAr),
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: isDark ? AppColors.goldLight : AppColors.deepForestOlive,
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: isDark ? AppColors.goldLight : AppColors.calmSageGreen,
      ),
    );
  }
}
