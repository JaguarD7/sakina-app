import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../data/models/quran_models.dart';
import '../../providers/quran_provider.dart';
import '../../providers/settings_provider.dart';

/// Full-screen organized, categorized, searchable directory of 16 Quran Reciters.
class QariPickerScreen extends StatelessWidget {
  final bool restartIfPlaying;

  const QariPickerScreen({super.key, this.restartIfPlaying = false});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final isAr = settings.isArabic;
    final isDark = settings.isDarkMode;

    return Scaffold(
      backgroundColor: isDark ? AppColors.nightBg : AppColors.warmOffWhite,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.nightCard : AppColors.deepForestOlive,
        foregroundColor: AppColors.warmOffWhite,
        title: Column(
          children: [
            Text(
              isAr ? 'قائمة القرّاء' : 'Quran Reciters',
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
                  ? '${ArabicUtils.formatInt(QariVoice.available.length)} قارئاً مرتّبين حسب المدرسة والتصنيف'
                  : '${QariVoice.available.length} reciters organized by school',
              style: TextStyle(
                fontSize: 11,
                color: AppColors.warmOffWhite.withValues(alpha: 0.78),
              ),
            ),
          ],
        ),
      ),
      body: _QariPickerBody(
        restartIfPlaying: restartIfPlaying,
        popOnSelect: false,
      ),
    );
  }
}

/// Reusable modal bottom sheet for choosing a categorized reciter inside the Mushaf reader.
Future<void> showOrganizedQariPickerSheet(
  BuildContext context, {
  bool restartIfPlaying = true,
}) async {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final isAr = context.read<SettingsProvider>().isArabic;
  final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: isDark ? AppColors.nightBg : AppColors.warmOffWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      maxChildSize: 0.94,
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
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              isAr
                  ? 'اختر القارئ (${ArabicUtils.formatInt(QariVoice.available.length)} قارئاً)'
                  : 'Choose Reciter (${QariVoice.available.length} Qaris)',
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 21,
                fontWeight: FontWeight.w700,
                color: titleColor,
              ),
            ),
          ),
          Expanded(
            child: _QariPickerBody(
              scrollController: scrollController,
              restartIfPlaying: restartIfPlaying,
              popOnSelect: true,
            ),
          ),
        ],
      ),
    ),
  );
}

class _QariPickerBody extends StatefulWidget {
  final ScrollController? scrollController;
  final bool restartIfPlaying;
  final bool popOnSelect;

  const _QariPickerBody({
    this.scrollController,
    required this.restartIfPlaying,
    required this.popOnSelect,
  });

  @override
  State<_QariPickerBody> createState() => _QariPickerBodyState();
}

class _QariPickerBodyState extends State<_QariPickerBody> {
  final TextEditingController _searchController = TextEditingController();
  QariCategory? _selectedCategory;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  IconData _categoryIcon(QariCategory cat) {
    switch (cat) {
      case QariCategory.haramain:
        return Icons.mosque_rounded;
      case QariCategory.gulf:
        return Icons.graphic_eq_rounded;
      case QariCategory.egypt:
        return Icons.auto_stories_rounded;
    }
  }

  List<QariVoice> _filtered() {
    final norm = ArabicUtils.normalizeArabic(_query.trim());
    return QariVoice.available.where((q) {
      if (_selectedCategory != null && q.category != _selectedCategory) {
        return false;
      }
      if (norm.isEmpty) return true;
      final hayAr = ArabicUtils.normalizeArabic('${q.nameAr} ${q.originAr}');
      final hayEn = '${q.nameEn} ${q.originEn}'.toLowerCase();
      return hayAr.contains(norm) || hayEn.contains(_query.trim().toLowerCase());
    }).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final quran = context.watch<QuranProvider>();
    final isAr = settings.isArabic;
    final isDark = settings.isDarkMode;

    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final textColor = isDark ? AppColors.nightText : AppColors.darkCharcoal;
    final mutedColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;

    final filtered = _filtered();
    final grouped = <QariCategory, List<QariVoice>>{};
    for (final cat in QariCategory.values) {
      final list = filtered.where((q) => q.category == cat).toList();
      if (list.isNotEmpty) grouped[cat] = list;
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _query = v),
            style: TextStyle(color: textColor, fontSize: 14),
            decoration: InputDecoration(
              hintText: isAr
                  ? 'ابحث عن قارئ...'
                  : 'Search reciter...',
              hintStyle: TextStyle(color: mutedColor, fontSize: 13),
              prefixIcon: Icon(Icons.search_rounded, color: titleColor),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                      icon: Icon(Icons.close_rounded, color: mutedColor),
                    )
                  : null,
              filled: true,
              fillColor: isDark ? AppColors.nightCard : AppColors.softCardTint,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.goldHairline),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.goldHairline),
              ),
            ),
          ),
        ),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              ChoiceChip(
                label: Text(
                  isAr
                      ? 'الكل (${ArabicUtils.formatInt(QariVoice.available.length)})'
                      : 'All (${QariVoice.available.length})',
                ),
                selected: _selectedCategory == null,
                selectedColor:
                    isDark ? AppColors.goldLight : AppColors.deepForestOlive,
                backgroundColor:
                    isDark ? AppColors.nightCard : AppColors.softCardTint,
                side: const BorderSide(color: AppColors.goldHairline),
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _selectedCategory == null
                      ? (isDark
                          ? AppColors.deepForestOliveDark
                          : AppColors.warmOffWhite)
                      : (isDark ? AppColors.nightText : AppColors.deepForestOlive),
                ),
                onSelected: (_) => setState(() => _selectedCategory = null),
              ),
              ...QariCategory.values.map((cat) {
                final selected = _selectedCategory == cat;
                final count = QariVoice.byCategory(cat).length;
                return Padding(
                  padding: const EdgeInsetsDirectional.only(start: 8),
                  child: ChoiceChip(
                    label: Text(
                      '${cat.shortLabel(isArabic: isAr)} (${ArabicUtils.formatInt(count, arabic: isAr)})',
                    ),
                    selected: selected,
                    selectedColor:
                        isDark ? AppColors.goldLight : AppColors.deepForestOlive,
                    backgroundColor:
                        isDark ? AppColors.nightCard : AppColors.softCardTint,
                    side: const BorderSide(color: AppColors.goldHairline),
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? (isDark
                              ? AppColors.deepForestOliveDark
                              : AppColors.warmOffWhite)
                          : (isDark
                              ? AppColors.nightText
                              : AppColors.deepForestOlive),
                    ),
                    onSelected: (_) => setState(() => _selectedCategory = cat),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: grouped.isEmpty
              ? Center(
                  child: Text(
                    isAr
                        ? 'لا توجد نتائج مطابقة للبحث'
                        : 'No matching reciters found',
                    style: TextStyle(color: mutedColor),
                  ),
                )
              : ListView(
                  controller: widget.scrollController,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                  children: [
                    for (final entry in grouped.entries) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
                        child: Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: AppColors.softGoldTint,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                _categoryIcon(entry.key),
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
                                    entry.key.label(isArabic: isAr),
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                      color: titleColor,
                                    ),
                                  ),
                                  Text(
                                    entry.key.subtitle(isArabic: isAr),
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
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.nightSurface
                                    : AppColors.pastelSage
                                        .withValues(alpha: 0.7),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                ArabicUtils.formatInt(
                                  entry.value.length,
                                  arabic: isAr,
                                ),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: titleColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      ...entry.value.map((q) {
                        final selected = q.id == settings.qari.id;
                        final isPreviewing =
                            quran.isSurahPlaying(1) && settings.qari.id == q.id;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: SakinaCard(
                            color: selected
                                ? (isDark
                                    ? AppColors.deepForestOliveMid
                                    : AppColors.pastelSage
                                        .withValues(alpha: 0.55))
                                : null,
                            borderRadius: 16,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              final wasActive =
                                  quran.isAudioPlaying || quran.isAudioLoading;
                              settings.setQari(q.id);
                              if (widget.popOnSelect) {
                                Navigator.of(context).pop();
                              }
                              if (widget.restartIfPlaying && wasActive) {
                                quran.restartWithCurrentQari();
                              }
                            },
                            child: Row(
                              children: [
                                Icon(
                                  selected
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked_rounded,
                                  color: selected
                                      ? AppColors.goldLight
                                      : mutedColor,
                                  size: 22,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isAr ? q.nameAr : q.nameEn,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: selected
                                              ? FontWeight.w800
                                              : FontWeight.w600,
                                          color: selected && isDark
                                              ? AppColors.pureWhite
                                              : textColor,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        q.origin(isArabic: isAr),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: selected && isDark
                                              ? AppColors.whiteMuted
                                              : mutedColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton.filledTonal(
                                  style: IconButton.styleFrom(
                                    backgroundColor: isPreviewing
                                        ? AppColors.mutedChampagneGold
                                        : AppColors.softGoldTint,
                                  ),
                                  tooltip: isPreviewing
                                      ? (isAr ? 'إيقاف مؤقت' : 'Pause')
                                      : (isAr
                                          ? 'تجربة سورة الفاتحة'
                                          : 'Preview Al-Fatihah'),
                                  onPressed: () {
                                    HapticFeedback.lightImpact();
                                    final fatiha = quran.surahByNumber(1);
                                    if (fatiha != null) {
                                      settings.setQari(q.id);
                                      quran.playSurah(
                                        fatiha,
                                        autoAdvanceNextSurah: false,
                                      );
                                    }
                                  },
                                  icon: Icon(
                                    isPreviewing
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    size: 20,
                                    color: isPreviewing
                                        ? AppColors.deepForestOliveDark
                                        : titleColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}
