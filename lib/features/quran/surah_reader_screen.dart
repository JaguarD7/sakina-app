import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../data/models/quran_models.dart';
import '../../data/repositories/quran_repository.dart';
import '../../providers/quran_provider.dart';
import '../../providers/settings_provider.dart';

/// Authentic 604-page Madinah Paper Mushaf Reader (default view) with
/// 1-tap toggle to classic Ayah list mode, inline Tafsir/Translation bottom sheet,
/// Jump-to-Page 1–604, Night Reading mode, and 16-reciter audio switcher.
class SurahReaderScreen extends StatefulWidget {
  final Surah surah;
  final int initialAyah;
  final int? initialPage;

  const SurahReaderScreen({
    super.key,
    required this.surah,
    this.initialAyah = 1,
    this.initialPage,
  });

  @override
  State<SurahReaderScreen> createState() => _SurahReaderScreenState();
}

class _SurahReaderScreenState extends State<SurahReaderScreen> {
  late PageController _pageController;
  final ScrollController _listScrollController = ScrollController();
  late int _currentPage;
  bool _mushafMode = true;
  bool _showTafsirInList = false;
  bool _showTranslationInList = false;
  int? _highlightedGlobalAyah;
  int? _lastAutoFlippedPage;

  @override
  void initState() {
    super.initState();
    final qp = context.read<QuranProvider>();
    _currentPage = (widget.initialPage ??
            qp.pageForAyah(widget.surah.number, widget.initialAyah))
        .clamp(1, 604);
    _pageController = PageController(initialPage: _currentPage - 1);
    _highlightedGlobalAyah = widget.initialAyah > 1
        ? qp
            .surahByNumber(widget.surah.number)
            ?.ayahs[widget.initialAyah - 1]
            .globalNumber
        : null;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context
          .read<QuranProvider>()
          .setLastRead(widget.surah.number, widget.initialAyah);
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _listScrollController.dispose();
    super.dispose();
  }

  void _onPageChanged(int pageIndex, QuranProvider quran) {
    final page = pageIndex + 1;
    setState(() => _currentPage = page);
    final items = quran.ayahsOnPage(page);
    if (items.isNotEmpty) {
      quran.setLastRead(items.first.surah.number, items.first.ayah.numberInSurah);
    }
  }

  Future<void> _showJumpToPageSheet(BuildContext context, bool isAr) async {
    final controller = TextEditingController(text: _currentPage.toString());
    final night = Theme.of(context).brightness == Brightness.dark;
    final titleColor = night ? AppColors.goldLight : AppColors.deepForestOlive;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          18,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isAr ? 'الانتقال إلى صفحة (١ – ٦٠٤)' : 'Jump to Page (1 – 604)',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: titleColor,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              autofocus: true,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: night ? AppColors.nightText : AppColors.darkCharcoal,
              ),
              decoration: InputDecoration(
                filled: true,
                fillColor: night ? AppColors.nightSurface : AppColors.softCardTint,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.goldHairline),
                ),
              ),
              onSubmitted: (_) {
                final target = int.tryParse(controller.text.trim());
                if (target != null && target >= 1 && target <= 604) {
                  Navigator.of(ctx).pop();
                  _pageController.animateToPage(
                    target - 1,
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOutCubic,
                  );
                }
              },
            ),
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor:
                    night ? AppColors.goldLight : AppColors.deepForestOlive,
                foregroundColor:
                    night ? AppColors.deepForestOliveDark : AppColors.warmOffWhite,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () {
                final target = int.tryParse(controller.text.trim());
                if (target != null && target >= 1 && target <= 604) {
                  Navigator.of(ctx).pop();
                  _pageController.animateToPage(
                    target - 1,
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOutCubic,
                  );
                }
              },
              child: Text(
                isAr ? 'انتقال' : 'Go',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showQariPicker(
    BuildContext context,
    SettingsProvider settings,
    QuranProvider quran,
    bool isAr,
  ) async {
    final night = Theme.of(context).brightness == Brightness.dark;
    final titleColor = night ? AppColors.goldLight : AppColors.deepForestOlive;
    final textColor = night ? AppColors.nightText : AppColors.deepForestOlive;
    final mutedColor = night ? AppColors.nightMuted : AppColors.mutedOlive;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.68,
        maxChildSize: 0.90,
        builder: (_, scrollController) => Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.goldHairline,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                isAr
                    ? 'اختر القارئ (${ArabicUtils.formatInt(QariVoice.available.length)} قارئاً)'
                    : 'Choose Reciter (${QariVoice.available.length} Qaris)',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: titleColor,
                ),
              ),
            ),
            Expanded(
              child: ListView.separated(
                controller: scrollController,
                itemCount: QariVoice.available.length,
                separatorBuilder: (_, _) =>
                    const Divider(indent: 16, endIndent: 16),
                itemBuilder: (_, i) {
                  final q = QariVoice.available[i];
                  final selected = q.id == settings.qari.id;
                  return ListTile(
                    leading: Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.record_voice_over_outlined,
                      color: selected ? AppColors.goldLight : mutedColor,
                    ),
                    title: Text(
                      isAr ? q.nameAr : q.nameEn,
                      style: TextStyle(
                        fontWeight:
                            selected ? FontWeight.w800 : FontWeight.w600,
                        color: textColor,
                      ),
                    ),
                    subtitle: Text(
                      isAr ? q.nameEn : q.nameAr,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: mutedColor,
                      ),
                    ),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      final wasActive =
                          quran.isAudioPlaying || quran.isAudioLoading;
                      settings.setQari(q.id);
                      Navigator.of(ctx).pop();
                      if (wasActive) {
                        quran.restartWithCurrentQari();
                      }
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAyahSheet(
    BuildContext context,
    Surah surah,
    Ayah ayah,
    bool isAr,
  ) async {
    final quran = context.read<QuranProvider>();
    final night = Theme.of(context).brightness == Brightness.dark;
    final titleColor = night ? AppColors.goldLight : AppColors.deepForestOlive;
    final textColor = night ? AppColors.nightText : AppColors.darkCharcoal;
    final mutedColor = night ? AppColors.nightMuted : AppColors.mutedOlive;
    setState(() => _highlightedGlobalAyah = ayah.globalNumber);
    await Future.wait([
      quran.ensureTafsirLoaded(),
      quran.ensureTranslationLoaded(),
    ]);
    if (!context.mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Consumer<QuranProvider>(
        builder: (_, qp, _) {
          final isPlaying =
              qp.isSingleAyahPlaying(surah.number, ayah.numberInSurah);
          final bookmarked =
              qp.isBookmarked(surah.number, ayah.numberInSurah);
          final tafsir = qp.tafsirFor(surah.number, ayah.numberInSurah);
          final translation =
              qp.translationFor(surah.number, ayah.numberInSurah);

          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.62,
            maxChildSize: 0.90,
            builder: (_, scroll) => SingleChildScrollView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.goldHairline,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Text(
                        isAr
                            ? '${surah.cleanArabicName} • آية ${ArabicUtils.formatInt(ayah.numberInSurah)}'
                            : '${surah.englishName} • ${surah.number}:${ayah.numberInSurah}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: titleColor,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        isAr
                            ? 'ص ${ArabicUtils.formatInt(ayah.page)}'
                            : 'p. ${ayah.page}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.sandWarmGold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: night
                          ? AppColors.nightSurface
                          : const Color(0xFFFBF6E8),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.sandWarmGold.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Directionality(
                      textDirection: TextDirection.rtl,
                      child: SelectableText(
                        '${ayah.text} ${ArabicUtils.formatAyahNumber(ayah.numberInSurah)}',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 22,
                          height: 2.0,
                          color: textColor,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: night
                              ? AppColors.goldLight
                              : AppColors.deepForestOlive,
                          foregroundColor: night
                              ? AppColors.deepForestOliveDark
                              : AppColors.warmOffWhite,
                        ),
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          qp.playSingleAyah(surah, ayah);
                        },
                        icon: Icon(
                          isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                        ),
                        label: Text(
                          isPlaying
                              ? (isAr ? 'إيقاف' : 'Pause')
                              : (isAr ? 'استماع للآية' : 'Play Ayah'),
                        ),
                      ),
                      IconButton.filledTonal(
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.softGoldTint,
                        ),
                        tooltip: isAr ? 'حفظ' : 'Bookmark',
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          qp.toggleBookmark(surah, ayah);
                        },
                        icon: Icon(
                          bookmarked
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          color: bookmarked ? AppColors.goldLight : titleColor,
                        ),
                      ),
                      IconButton.filledTonal(
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.softGoldTint,
                        ),
                        tooltip: isAr ? 'مشاركة' : 'Share',
                        onPressed: () {
                          SharePlus.instance.share(
                            ShareParams(
                              text:
                                  '﴿ ${ayah.text} ﴾\n— ${surah.cleanArabicName} (${ayah.numberInSurah})\nتطبيق سَكِينَة',
                            ),
                          );
                        },
                        icon: Icon(
                          Icons.share_outlined,
                          color: titleColor,
                        ),
                      ),
                    ],
                  ),
                  if (tafsir != null) ...[
                    const SizedBox(height: 16),
                    const Text(
                      'التفسير الميسر (مجمع الملك فهد)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.sandWarmGold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      tafsir,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.75,
                        color: textColor,
                      ),
                    ),
                  ],
                  if (translation != null) ...[
                    const SizedBox(height: 14),
                    Text(
                      'Sahih International Translation',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: night
                            ? AppColors.sageLight
                            : AppColors.calmSageGreen,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        translation,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13.5,
                          height: 1.6,
                          color: mutedColor,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final quran = context.watch<QuranProvider>();
    final isAr = settings.isArabic;
    final night = settings.quranNightMode;

    // Auto-flip paper page smoothly when continuous recitation moves to a new page.
    final playingPage = quran.playingPage;
    if (_mushafMode &&
        quran.isAudioPlaying &&
        playingPage != null &&
        playingPage != _currentPage &&
        playingPage != _lastAutoFlippedPage) {
      _lastAutoFlippedPage = playingPage;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pageController.hasClients) {
          _pageController.animateToPage(
            playingPage - 1,
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
          );
        }
      });
    }

    final pageItems = quran.ayahsOnPage(_currentPage);
    final activeSurah =
        pageItems.isNotEmpty ? pageItems.first.surah : widget.surah;
    final bg = night ? AppColors.nightBg : const Color(0xFFEDE3CC);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: night ? AppColors.nightCard : AppColors.deepForestOlive,
        foregroundColor: AppColors.warmOffWhite,
        title: GestureDetector(
          onTap: () => _showJumpToPageSheet(context, isAr),
          child: Column(
            children: [
              Text(
                isAr ? activeSurah.cleanArabicName : activeSurah.englishName,
                style: const TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.goldLight,
                  height: 1.05,
                ),
              ),
              Text(
                isAr
                    ? 'صفحة ${ArabicUtils.formatInt(_currentPage)} من ٦٠٤'
                    : 'Page $_currentPage of 604',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.warmOffWhite.withValues(alpha: 0.78),
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            tooltip: _mushafMode
                ? (isAr ? 'عرض كقائمة آيات' : 'Switch to List View')
                : (isAr ? 'عرض كمصحف ورقي' : 'Switch to Paper Mushaf'),
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() => _mushafMode = !_mushafMode);
            },
            icon: Icon(
              _mushafMode ? Icons.view_agenda_outlined : Icons.menu_book_rounded,
              color: AppColors.goldLight,
            ),
          ),
          IconButton(
            tooltip: isAr ? 'الوضع الليلي' : 'Night Mode',
            onPressed: settings.toggleQuranNightMode,
            icon: Icon(
              night ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              color: AppColors.warmOffWhite,
            ),
          ),
          IconButton(
            tooltip: isAr ? 'الانتقال لصفحة' : 'Jump to Page',
            onPressed: () => _showJumpToPageSheet(context, isAr),
            icon: const Icon(
              Icons.find_in_page_outlined,
              color: AppColors.warmOffWhite,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (quran.audioError != null)
            Container(
              width: double.infinity,
              color: AppColors.warningAmber.withValues(alpha: 0.22),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Text(
                quran.audioError!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: night ? AppColors.warmOffWhite : AppColors.darkCharcoal,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          Expanded(
            child: _mushafMode
                ? Directionality(
                    textDirection: TextDirection.rtl,
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: quran.totalPages,
                      onPageChanged: (idx) => _onPageChanged(idx, quran),
                      itemBuilder: (context, idx) {
                        final pageNum = idx + 1;
                        return _MushafPaperPage(
                          pageNumber: pageNum,
                          items: quran.ayahsOnPage(pageNum),
                          nightMode: night,
                          fontSize: settings.quranFontSize,
                          isArabic: isAr,
                          playingGlobalAyah: (quran.isAudioPlaying &&
                                  quran.playingSurah != null &&
                                  quran.playingAyah != null)
                              ? quran
                                  .surahByNumber(quran.playingSurah!)
                                  ?.ayahs[quran.playingAyah! - 1]
                                  .globalNumber
                              : null,
                          highlightedGlobalAyah: _highlightedGlobalAyah,
                          onTapAyah: (surah, ayah) =>
                              _showAyahSheet(context, surah, ayah, isAr),
                          onTapPageNumber: () =>
                              _showJumpToPageSheet(context, isAr),
                        );
                      },
                    ),
                  )
                : _buildListMode(context, activeSurah, quran, settings, night, isAr),
          ),
          // Persistent Bottom Audio Bar with 16-Reciter Switcher & Scrubber
          _buildBottomAudioBar(
            context,
            activeSurah,
            quran,
            settings,
            night,
            isAr,
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration d) {
    final totalSeconds = d.inSeconds < 0 ? 0 : d.inSeconds;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    final m = minutes.toString().padLeft(2, '0');
    final s = seconds.toString().padLeft(2, '0');
    if (hours > 0) return '$hours:$m:$s';
    return '$m:$s';
  }

  void _jumpToSurahPage(int surahNumber, QuranProvider quran) {
    if (!_mushafMode || !_pageController.hasClients) return;
    final targetPage = quran.pageForSurah(surahNumber);
    _pageController.animateToPage(
      (targetPage - 1).clamp(0, quran.totalPages - 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  Widget _buildBottomAudioBar(
    BuildContext context,
    Surah activeSurah,
    QuranProvider quran,
    SettingsProvider settings,
    bool night,
    bool isAr,
  ) {
    final isSurahMode = quran.isSurahMode && quran.playingSurah != null;
    final isSingleMode = quran.isSingleAyahMode && quran.playingAyah != null;
    final playingSurahObj =
        quran.playingSurah != null ? quran.surahByNumber(quran.playingSurah!) : null;
    final isPlaying = quran.isAudioPlaying;

    final String subtitle;
    if (quran.isAudioLoading) {
      subtitle = isAr ? 'جاري تحميل التلاوة...' : 'Loading recitation...';
    } else if (isSurahMode && playingSurahObj != null) {
      subtitle = isAr
          ? 'سورة ${playingSurahObj.cleanArabicName} (متواصلة) • اضغط لتغيير القارئ'
          : '${playingSurahObj.englishName} (Continuous) • Tap to change';
    } else if (isSingleMode) {
      subtitle = isAr
          ? 'آية ${ArabicUtils.formatInt(quran.playingAyah!)} (آية واحدة) • اضغط لتغيير القارئ'
          : 'Ayah ${quran.playingAyah} (Single Ayah) • Tap to change';
    } else {
      subtitle = isAr
          ? 'اضغط لاختيار القارئ (${ArabicUtils.formatInt(QariVoice.available.length)} قارئاً)'
          : 'Tap to pick reciter (${QariVoice.available.length})';
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
      decoration: BoxDecoration(
        color: night ? AppColors.nightCard : AppColors.deepForestOlive,
        border: Border(
          top: BorderSide(
            color: AppColors.sandWarmGold.withValues(alpha: 0.45),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSurahMode)
              StreamBuilder<Duration?>(
                stream: quran.audioDurationStream,
                builder: (_, durSnap) {
                  final duration = durSnap.data ?? Duration.zero;
                  final maxMs = duration.inMilliseconds;
                  return StreamBuilder<Duration>(
                    stream: quran.audioPositionStream,
                    builder: (_, posSnap) {
                      final position = posSnap.data ?? Duration.zero;
                      final posMs = maxMs > 0
                          ? position.inMilliseconds.clamp(0, maxMs)
                          : 0;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Row(
                          children: [
                            Text(
                              _formatDuration(position),
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.whiteMuted
                                    .withValues(alpha: 0.85),
                              ),
                            ),
                            Expanded(
                              child: SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  trackHeight: 2.5,
                                  thumbShape: const RoundSliderThumbShape(
                                    enabledThumbRadius: 5.5,
                                  ),
                                  overlayShape: const RoundSliderOverlayShape(
                                    overlayRadius: 12,
                                  ),
                                  activeTrackColor: AppColors.goldLight,
                                  inactiveTrackColor:
                                      Colors.white.withValues(alpha: 0.22),
                                  thumbColor: AppColors.goldLight,
                                ),
                                child: Slider(
                                  value: posMs.toDouble(),
                                  max: maxMs > 0 ? maxMs.toDouble() : 1.0,
                                  onChanged: maxMs > 0
                                      ? (val) => quran.seekAudio(
                                            Duration(milliseconds: val.round()),
                                          )
                                      : null,
                                ),
                              ),
                            ),
                            Text(
                              _formatDuration(duration),
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.whiteMuted
                                    .withValues(alpha: 0.85),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () =>
                        _showQariPicker(context, settings, quran, isAr),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.record_voice_over_rounded,
                            color: AppColors.goldLight,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isAr
                                      ? settings.qari.nameAr
                                      : settings.qari.nameEn,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.warmOffWhite,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: AppColors.whiteMuted
                                        .withValues(alpha: 0.78),
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (!isSurahMode && !isSingleMode) ...[
                  IconButton(
                    tooltip: isAr ? 'تصغير الخط' : 'Decrease Font',
                    visualDensity: VisualDensity.compact,
                    onPressed: () =>
                        settings.setQuranFontSize(settings.quranFontSize - 1.5),
                    icon: const Icon(
                      Icons.text_decrease_rounded,
                      color: AppColors.warmOffWhite,
                      size: 19,
                    ),
                  ),
                  IconButton(
                    tooltip: isAr ? 'تكبير الخط' : 'Increase Font',
                    visualDensity: VisualDensity.compact,
                    onPressed: () =>
                        settings.setQuranFontSize(settings.quranFontSize + 1.5),
                    icon: const Icon(
                      Icons.text_increase_rounded,
                      color: AppColors.warmOffWhite,
                      size: 19,
                    ),
                  ),
                ],
                if (isSurahMode)
                  IconButton(
                    tooltip: isAr ? 'السورة السابقة' : 'Previous Surah',
                    visualDensity: VisualDensity.compact,
                    onPressed: () async {
                      final prevNum = await quran.playPreviousSurah();
                      if (prevNum != null && mounted) {
                        _jumpToSurahPage(prevNum, quran);
                      }
                    },
                    icon: const Icon(
                      Icons.skip_previous_rounded,
                      color: AppColors.warmOffWhite,
                      size: 22,
                    ),
                  ),
                IconButton(
                  tooltip: isSurahMode && playingSurahObj != null
                      ? (isPlaying
                          ? (isAr ? 'إيقاف مؤقت' : 'Pause')
                          : (isAr ? 'متابعة السورة' : 'Resume Surah'))
                      : (isSingleMode
                          ? (isAr ? 'إيقاف الآية' : 'Stop Ayah')
                          : (isAr ? 'تشغيل السورة كاملة' : 'Play Full Surah')),
                  onPressed: () {
                    if (isSurahMode && playingSurahObj != null) {
                      quran.playSurah(playingSurahObj);
                    } else if (isSingleMode) {
                      if (isPlaying) {
                        quran.stopAudio();
                      } else if (quran.playingSurah != null &&
                          quran.playingAyah != null) {
                        final s = quran.surahByNumber(quran.playingSurah!);
                        if (s != null &&
                            quran.playingAyah! >= 1 &&
                            quran.playingAyah! <= s.ayahs.length) {
                          quran.playSingleAyah(
                            s,
                            s.ayahs[quran.playingAyah! - 1],
                          );
                        }
                      }
                    } else {
                      quran.playSurah(activeSurah);
                    }
                  },
                  icon: Icon(
                    isPlaying
                        ? Icons.pause_circle_filled_rounded
                        : Icons.play_circle_fill_rounded,
                    size: 36,
                    color: AppColors.goldLight,
                  ),
                ),
                if (isSurahMode) ...[
                  IconButton(
                    tooltip: isAr ? 'إيقاف' : 'Stop',
                    visualDensity: VisualDensity.compact,
                    onPressed: quran.stopAudio,
                    icon: const Icon(
                      Icons.stop_circle_outlined,
                      color: AppColors.warmOffWhite,
                      size: 22,
                    ),
                  ),
                  IconButton(
                    tooltip: isAr ? 'السورة التالية' : 'Next Surah',
                    visualDensity: VisualDensity.compact,
                    onPressed: () async {
                      final nextNum = await quran.playNextSurah();
                      if (nextNum != null && mounted) {
                        _jumpToSurahPage(nextNum, quran);
                      }
                    },
                    icon: const Icon(
                      Icons.skip_next_rounded,
                      color: AppColors.warmOffWhite,
                      size: 22,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListMode(
    BuildContext context,
    Surah surah,
    QuranProvider quran,
    SettingsProvider settings,
    bool night,
    bool isAr,
  ) {
    final card = night ? AppColors.nightCard : AppColors.softCardElevated;
    final fg = night ? AppColors.nightText : AppColors.darkCharcoal;
    final muted = night ? AppColors.nightMuted : AppColors.mutedOlive;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              FilterChip(
                label: Text(isAr ? 'التفسير' : 'Tafsir'),
                selected: _showTafsirInList,
                onSelected: (_) async {
                  await quran.ensureTafsirLoaded();
                  if (mounted) {
                    setState(() => _showTafsirInList = !_showTafsirInList);
                  }
                },
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: Text(isAr ? 'الترجمة' : 'English'),
                selected: _showTranslationInList,
                onSelected: (_) async {
                  await quran.ensureTranslationLoaded();
                  if (mounted) {
                    setState(
                      () => _showTranslationInList = !_showTranslationInList,
                    );
                  }
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            controller: _listScrollController,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            itemCount: surah.ayahs.length,
            itemBuilder: (_, index) {
              final ayah = surah.ayahs[index];
              final isPlaying = quran.isSingleAyahPlaying(
                surah.number,
                ayah.numberInSurah,
              );
              final bookmarked =
                  quran.isBookmarked(surah.number, ayah.numberInSurah);
              final tafsir = _showTafsirInList
                  ? quran.tafsirFor(surah.number, ayah.numberInSurah)
                  : null;
              final translation = _showTranslationInList
                  ? quran.translationFor(surah.number, ayah.numberInSurah)
                  : null;

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isPlaying
                      ? AppColors.sandWarmGold.withValues(alpha: 0.14)
                      : card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isPlaying
                        ? AppColors.sandWarmGold
                        : AppColors.goldHairline,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text(
                          ArabicUtils.formatInt(ayah.numberInSurah, arabic: isAr),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.sandWarmGold,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => quran.playSingleAyah(surah, ayah),
                          icon: Icon(
                            isPlaying
                                ? Icons.pause_circle_filled_rounded
                                : Icons.play_circle_outline_rounded,
                            color: AppColors.deepForestOlive,
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => quran.toggleBookmark(surah, ayah),
                          icon: Icon(
                            bookmarked
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            color: bookmarked
                                ? AppColors.sandWarmGold
                                : muted,
                          ),
                        ),
                      ],
                    ),
                    Directionality(
                      textDirection: TextDirection.rtl,
                      child: SelectableText(
                        '${ayah.text} ${ArabicUtils.formatAyahNumber(ayah.numberInSurah)}',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: settings.quranFontSize,
                          height: 2.0,
                          color: fg,
                        ),
                      ),
                    ),
                    if (tafsir != null) ...[
                      const SizedBox(height: 8),
                      Text(tafsir,
                          style: TextStyle(
                              fontSize: 13, height: 1.65, color: muted)),
                    ],
                    if (translation != null) ...[
                      const SizedBox(height: 6),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(translation,
                            style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12.5,
                                color: muted)),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _MushafPaperPage extends StatefulWidget {
  final int pageNumber;
  final List<MushafPageAyah> items;
  final bool nightMode;
  final double fontSize;
  final bool isArabic;
  final int? playingGlobalAyah;
  final int? highlightedGlobalAyah;
  final void Function(Surah, Ayah) onTapAyah;
  final VoidCallback onTapPageNumber;

  const _MushafPaperPage({
    required this.pageNumber,
    required this.items,
    required this.nightMode,
    required this.fontSize,
    required this.isArabic,
    required this.playingGlobalAyah,
    required this.highlightedGlobalAyah,
    required this.onTapAyah,
    required this.onTapPageNumber,
  });

  @override
  State<_MushafPaperPage> createState() => _MushafPaperPageState();
}

class _MushafPaperPageState extends State<_MushafPaperPage> {
  final List<TapGestureRecognizer> _recognizers = [];

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  void _clearRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  @override
  Widget build(BuildContext context) {
    _clearRecognizers();

    final night = widget.nightMode;
    final items = widget.items;
    final first = items.isNotEmpty ? items.first : null;
    final textColor = night ? AppColors.nightText : const Color(0xFF1E221D);
    final headerColor =
        night ? AppColors.goldLight : AppColors.deepForestOlive;

    // Group contiguous ayahs by Surah so inline Surah Banners render cleanly
    final sections = <List<MushafPageAyah>>[];
    for (final entry in items) {
      if (sections.isEmpty ||
          sections.last.first.surah.number != entry.surah.number) {
        sections.add([entry]);
      } else {
        sections.last.add(entry);
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(
            begin: widget.pageNumber.isOdd
                ? Alignment.centerLeft
                : Alignment.centerRight,
            end: widget.pageNumber.isOdd
                ? Alignment.centerRight
                : Alignment.centerLeft,
            colors: night
                ? const [Color(0xFF142019), Color(0xFF19261E), Color(0xFF142019)]
                : const [Color(0xFFF3E9D0), Color(0xFFFBF6E8), Color(0xFFF6EDD7)],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: night ? 0.35 : 0.12),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: CustomPaint(
            painter: MushafPageFramePainter(
              pageNumber: widget.pageNumber,
              nightMode: night,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
              child: Column(
                children: [
                  // Top inside-frame header: Surah Name & Juz'
                  if (first != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Text(
                            first.surah.cleanArabicName,
                            style: TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: headerColor,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'الجزء ${ArabicUtils.formatInt(first.ayah.juz)}',
                            style: TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: headerColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  Container(
                    height: 0.7,
                    color: AppColors.sandWarmGold.withValues(alpha: 0.45),
                  ),
                  const SizedBox(height: 8),

                  // Flowing justified Quranic prose matching a real paper Mushaf
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (widget.pageNumber == 1 || widget.pageNumber == 2)
                            const SizedBox(height: 18),
                          ...sections.map((section) {
                            final s = section.first.surah;
                            final startsSurah =
                                section.first.ayah.numberInSurah == 1;
                            final spans = <InlineSpan>[];

                            for (final entry in section) {
                              final a = entry.ayah;
                              final isActive =
                                  a.globalNumber == widget.playingGlobalAyah ||
                                      a.globalNumber ==
                                          widget.highlightedGlobalAyah;
                              final rec = TapGestureRecognizer()
                                ..onTap = () => widget.onTapAyah(s, a);
                              _recognizers.add(rec);

                              spans.add(
                                TextSpan(
                                  text: '${a.text} ',
                                  recognizer: rec,
                                  style: TextStyle(
                                    backgroundColor: isActive
                                        ? AppColors.sandWarmGold.withValues(
                                            alpha: night ? 0.28 : 0.24)
                                        : null,
                                  ),
                                ),
                              );
                              spans.add(
                                TextSpan(
                                  text:
                                      '${ArabicUtils.formatAyahNumber(a.numberInSurah)} ',
                                  recognizer: rec,
                                  style: TextStyle(
                                    color: night
                                        ? AppColors.goldLight
                                        : AppColors.sandWarmGold,
                                    fontSize: widget.fontSize * 0.82,
                                    fontWeight: FontWeight.w700,
                                    backgroundColor: isActive
                                        ? AppColors.sandWarmGold.withValues(
                                            alpha: night ? 0.28 : 0.24)
                                        : null,
                                  ),
                                ),
                              );
                            }

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (startsSurah) ...[
                                  Container(
                                    margin: const EdgeInsets.only(
                                        top: 8, bottom: 8),
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 7, horizontal: 14),
                                    decoration: BoxDecoration(
                                      color: night
                                          ? AppColors.deepForestOlive
                                              .withValues(alpha: 0.72)
                                          : const Color(0xFFEEE2C4),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: AppColors.sandWarmGold,
                                        width: 1.0,
                                      ),
                                    ),
                                    child: Text(
                                      s.name,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontFamily: 'Amiri',
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                        color: night
                                            ? AppColors.goldLight
                                            : AppColors.deepForestOlive,
                                      ),
                                    ),
                                  ),
                                  if (s.showBasmalahHeader)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: Text(
                                        'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontFamily: 'Amiri',
                                          fontSize: widget.fontSize * 0.94,
                                          color: textColor,
                                        ),
                                      ),
                                    ),
                                ],
                                Text.rich(
                                  TextSpan(children: spans),
                                  textAlign: (widget.pageNumber == 1 ||
                                          widget.pageNumber == 2)
                                      ? TextAlign.center
                                      : TextAlign.justify,
                                  style: TextStyle(
                                    fontFamily: 'Amiri',
                                    fontSize: widget.fontSize,
                                    height: 1.98,
                                    color: textColor,
                                  ),
                                ),
                              ],
                            );
                          }),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 6),
                  // Bottom ornamental page number badge
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: widget.onTapPageNumber,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 3),
                      decoration: BoxDecoration(
                        color: night
                            ? Colors.white.withValues(alpha: 0.08)
                            : const Color(0xFFEEE2C4),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.sandWarmGold.withValues(alpha: 0.65),
                          width: 0.85,
                        ),
                      ),
                      child: Text(
                        ArabicUtils.formatInt(widget.pageNumber, arabic: true),
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: headerColor,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
