import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../data/models/quran_models.dart';
import '../../providers/quran_provider.dart';
import '../../providers/settings_provider.dart';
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
    final isAr = context.watch<SettingsProvider>().isArabic;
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
                      style: const TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: AppColors.deepForestOlive,
                      ),
                    ),
                    const Spacer(),
                    LanguageTogglePill(
                      isArabic: isAr,
                      onToggle: () async {
                        final settings = context.read<SettingsProvider>();
                        await settings.setLanguage(isAr ? 'en' : 'ar');
                        if (!context.mounted) return;
                        await context.read<QuranProvider>().syncDailyAyahWidget();
                      },
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.softGoldTint,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        isAr ? 'حفص' : 'Hafs',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.deepForestOlive,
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
                  decoration: InputDecoration(
                    hintText: isAr
                        ? 'ابحث عن سورة، جزء، أو آية...'
                        : 'Search Surah, Juz\', or Ayah...',
                    hintStyle: const TextStyle(
                      color: AppColors.mutedOlive,
                      fontSize: 13.5,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.deepForestOlive,
                    ),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(
                              Icons.close_rounded,
                              color: AppColors.mutedOlive,
                              size: 20,
                            ),
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.softCardTint,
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
                const SizedBox(height: 12),
                if (_query.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.softCardTint,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.goldHairline),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      indicatorSize: TabBarIndicatorSize.tab,
                      dividerColor: Colors.transparent,
                      indicator: BoxDecoration(
                        color: AppColors.deepForestOlive,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      labelColor: AppColors.warmOffWhite,
                      unselectedLabelColor: AppColors.mutedOlive,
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
                        ? _buildSearchResults(quran, isAr)
                        : TabBarView(
                            controller: _tabController,
                            children: [
                              _buildSurahsTab(quran.surahs, quran, isAr),
                              _buildJuzTab(quran, isAr),
                              _buildBookmarksTab(quran, isAr),
                            ],
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults(QuranProvider quran, bool isAr) {
    final surahs = quran.searchSurahs(_query);
    final juzList = quran.searchJuz(_query);
    final ayahs = quran.searchAyahs(_query);

    if (surahs.isEmpty && juzList.isEmpty && ayahs.isEmpty) {
      return Center(
        child: Text(
          isAr ? 'لا توجد نتائج مطابقة' : 'No matching results found',
          style: const TextStyle(color: AppColors.mutedOlive),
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
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.deepForestOlive,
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
                        style: const TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 19,
                          height: 1.8,
                          color: AppColors.darkCharcoal,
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
            child: SakinaCard(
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

  Widget _buildJuzTab(QuranProvider quran, bool isAr) {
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
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.deepForestOlive,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        startSurah == null
                            ? juz.arabicName
                            : isAr
                                ? 'يبدأ من ${startSurah.cleanArabicName} • آية ${ArabicUtils.formatInt(juz.startAyah)}'
                                : 'Starts at ${startSurah.englishName} • Ayah ${juz.startAyah}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.mutedOlive,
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

  Widget _buildBookmarksTab(QuranProvider quran, bool isAr) {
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
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.deepForestOlive,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isAr
                    ? 'اضغط على أيقونة الحفظ بجانب أي آية للرجوع إليها سريعاً'
                    : 'Tap the bookmark icon on any Ayah to save it here.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.mutedOlive,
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
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.deepForestOlive,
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
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 19,
                          color: AppColors.mutedOlive,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  bm.preview,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 19,
                    height: 1.8,
                    color: AppColors.darkCharcoal,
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
    final quran = context.watch<QuranProvider>();
    final bookmarked = quran.isBookmarked(surah.number, 1);
    final isPlaying =
        quran.isAudioPlaying && quran.playingSurah == surah.number;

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
                      color: AppColors.deepForestOlive,
                    ),
                  ),
                  Text(
                    isAr
                        ? '${ArabicUtils.formatInt(surah.ayahs.length)} آية • ${surah.revelationLabel(isArabic: true)} • ص ${ArabicUtils.formatInt(surah.ayahs.first.page)}'
                        : '${surah.englishTranslation} • ${surah.ayahs.length} Ayahs • p. ${surah.ayahs.first.page}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.mutedOlive,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: isAr ? 'استماع للسورة' : 'Play Surah',
              onPressed: () {
                if (isPlaying) {
                  quran.stopAudio();
                } else {
                  quran.playAyah(surah, surah.ayahs.first, continuous: true);
                }
              },
              icon: Icon(
                isPlaying
                    ? Icons.pause_circle_filled_rounded
                    : Icons.volume_up_outlined,
                size: 20,
                color: isPlaying
                    ? AppColors.sandWarmGold
                    : AppColors.calmSageGreen,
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
                color: bookmarked
                    ? AppColors.sandWarmGold
                    : AppColors.mutedOlive,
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
    return SizedBox(
      width: 44,
      height: 44,
      child: CustomPaint(
        painter: const IslamicStarBadgePainter(),
        child: Center(
          child: Text(
            ArabicUtils.formatInt(number, arabic: isAr),
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: AppColors.deepForestOlive,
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
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppColors.calmSageGreen,
      ),
    );
  }
}
