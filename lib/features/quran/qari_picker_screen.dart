import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../data/models/quran_models.dart';
import '../../providers/quran_provider.dart';
import '../../providers/settings_provider.dart';

/// Full-screen organized Voice Studio directory of 16 Quran Reciters.
class QariPickerScreen extends StatelessWidget {
  final bool restartIfPlaying;

  const QariPickerScreen({super.key, this.restartIfPlaying = false});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final quran = context.watch<QuranProvider>();
    final palette = context.palette;
    final isAr = settings.isArabic;

    return Scaffold(
      backgroundColor: palette.bg,
      appBar: AppBar(
        backgroundColor: palette.isDark ? palette.card : palette.primary,
        foregroundColor: AppColors.warmOffWhite,
        title: Column(
          children: [
            Text(
              isAr ? 'استوديو القرّاء' : 'Quran Reciters Studio',
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: palette.accentLight,
                height: 1.05,
              ),
            ),
            Text(
              isAr
                  ? '${ArabicUtils.formatInt(QariVoice.available.length)} قارئاً مرتّبين حسب المدرسة والتلاوة'
                  : '${QariVoice.available.length} reciters organized by school',
              style: TextStyle(
                fontSize: 11,
                color: AppColors.warmOffWhite.withValues(alpha: 0.78),
              ),
            ),
          ],
        ),
        actions: [
          if (quran.previewingQariId != null)
            IconButton(
              tooltip: isAr ? 'إيقاف المعاينة' : 'Stop preview',
              onPressed: quran.stopAudio,
              icon: Icon(
                Icons.stop_circle_rounded,
                color: palette.accentLight,
              ),
            ),
        ],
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
  final palette = context.palette;
  final isAr = context.read<SettingsProvider>().isArabic;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: palette.bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.82,
      maxChildSize: 0.94,
      builder: (_, scrollController) => Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: palette.border,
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
                color: palette.primary,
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
  bool _showFavoritesOnly = false;
  final Set<QariCategory> _collapsedCategories = {};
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

  List<QariVoice> _filtered(SettingsProvider settings) {
    final norm = ArabicUtils.normalizeArabic(_query.trim());
    final queryLower = _query.trim().toLowerCase();
    return QariVoice.available.where((q) {
      if (_showFavoritesOnly && !settings.isFavoriteQari(q.id)) {
        return false;
      }
      if (!_showFavoritesOnly &&
          _selectedCategory != null &&
          q.category != _selectedCategory) {
        return false;
      }
      if (norm.isEmpty) return true;
      final hayAr =
          ArabicUtils.normalizeArabic('${q.nameAr} ${q.originAr} ${q.styleAr}');
      final hayEn = '${q.nameEn} ${q.originEn}'.toLowerCase();
      return hayAr.contains(norm) || hayEn.contains(queryLower);
    }).toList(growable: false);
  }

  Future<void> _selectQari(
    BuildContext context,
    QariVoice q,
    SettingsProvider settings,
    QuranProvider quran,
    bool isAr,
  ) async {
    HapticFeedback.selectionClick();
    final wasRegularPlayback =
        (quran.isAudioPlaying || quran.isAudioLoading) &&
            quran.previewingQariId == null;
    final wasPreviewingDifferent =
        quran.previewingQariId != null && quran.previewingQariId != q.id;

    await settings.setQari(q.id);
    if (wasPreviewingDifferent) {
      await quran.stopAudio();
    }
    await quran.refreshDownloads();
    if (widget.restartIfPlaying && wasRegularPlayback) {
      await quran.restartWithCurrentQari();
    }
    if (!context.mounted) return;
    if (widget.popOnSelect) {
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 2),
            content: Text(
              isAr
                  ? 'تم اعتماد القارئ: ${q.nameAr}'
                  : 'Reciter selected: ${q.nameEn}',
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final quran = context.watch<QuranProvider>();
    final palette = context.palette;
    final isAr = settings.isArabic;
    final activeQari = settings.qari;

    final isHeroPlaying = quran.isQariPreviewPlaying(activeQari.id);
    final isHeroLoading = quran.isQariPreviewLoading(activeQari.id);
    final isHeroActive = quran.isQariPreviewActive(activeQari.id);

    final filtered = _filtered(settings);
    final grouped = <QariCategory, List<QariVoice>>{};
    for (final cat in QariCategory.values) {
      final list = filtered.where((q) => q.category == cat).toList();
      if (list.isNotEmpty) grouped[cat] = list;
    }

    final previewingId = quran.previewingQariId;
    final previewingOther = previewingId != null &&
        previewingId != activeQari.id &&
        (quran.isAudioPlaying || quran.isAudioLoading);
    final previewingQari =
        previewingOther ? QariVoice.byId(previewingId) : null;

    return Column(
      children: [
        // Active Reciter Hero Card
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: SakinaCard(
            gradient: palette.heroGradient,
            borderRadius: 20,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            showArabesque: true,
            child: Row(
              children: [
                Material(
                  color: isHeroActive
                      ? palette.accentLight
                      : Colors.white.withValues(alpha: 0.16),
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () {
                      HapticFeedback.lightImpact();
                      quran.toggleQariPreview(activeQari);
                    },
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: isHeroLoading
                          ? Padding(
                              padding: const EdgeInsets.all(12),
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: isHeroActive
                                    ? palette.primaryDark
                                    : palette.accentLight,
                              ),
                            )
                          : Icon(
                              isHeroPlaying
                                  ? Icons.stop_rounded
                                  : Icons.play_arrow_rounded,
                              color: isHeroActive
                                  ? palette.primaryDark
                                  : palette.accentLight,
                              size: 24,
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: palette.accentLight.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              isAr ? 'القارئ المختار' : 'Active Reciter',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: palette.accentLight,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              activeQari.category.shortLabel(isArabic: isAr),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5,
                                color: AppColors.warmOffWhite
                                    .withValues(alpha: 0.78),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        isAr ? activeQari.nameAr : activeQari.nameEn,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.pureWhite,
                        ),
                      ),
                      Text(
                        '${activeQari.origin(isArabic: isAr)} • ${activeQari.styleAr}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.2,
                          color: AppColors.warmOffWhite.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Search bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _query = v),
            style: TextStyle(color: palette.text, fontSize: 14),
            decoration: InputDecoration(
              hintText: isAr
                  ? 'ابحث عن قارئ أو مدرسة...'
                  : 'Search reciter or school...',
              hintStyle: TextStyle(color: palette.muted, fontSize: 13),
              prefixIcon: Icon(Icons.search_rounded, color: palette.primary),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                      icon: Icon(Icons.close_rounded, color: palette.muted),
                    )
                  : null,
              filled: true,
              fillColor: palette.card,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: palette.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: palette.border),
              ),
            ),
          ),
        ),

        // Filter Chips
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _QariFilterChip(
                label: isAr
                    ? 'الكل (${ArabicUtils.formatInt(QariVoice.available.length)})'
                    : 'All (${QariVoice.available.length})',
                selected: !_showFavoritesOnly && _selectedCategory == null,
                palette: palette,
                onTap: () => setState(() {
                  _showFavoritesOnly = false;
                  _selectedCategory = null;
                }),
              ),
              const SizedBox(width: 8),
              _QariFilterChip(
                icon: Icons.star_rounded,
                label: isAr
                    ? 'المفضلة (${ArabicUtils.formatInt(settings.favoriteQariIds.length)})'
                    : 'Favorites (${settings.favoriteQariIds.length})',
                selected: _showFavoritesOnly,
                palette: palette,
                onTap: () => setState(() => _showFavoritesOnly = true),
              ),
              ...QariCategory.values.map((cat) {
                final count = QariVoice.byCategory(cat).length;
                return Padding(
                  padding: const EdgeInsetsDirectional.only(start: 8),
                  child: _QariFilterChip(
                    icon: _categoryIcon(cat),
                    label:
                        '${cat.shortLabel(isArabic: isAr)} (${ArabicUtils.formatInt(count, arabic: isAr)})',
                    selected: !_showFavoritesOnly && _selectedCategory == cat,
                    palette: palette,
                    onTap: () => setState(() {
                      _showFavoritesOnly = false;
                      _selectedCategory = cat;
                    }),
                  ),
                );
              }),
            ],
          ),
        ),

        if (quran.audioError != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              quran.audioError!,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.warningAmber,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

        const SizedBox(height: 6),

        // Reciter List
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _showFavoritesOnly
                              ? Icons.star_border_rounded
                              : Icons.search_off_rounded,
                          size: 42,
                          color: palette.muted.withValues(alpha: 0.6),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _showFavoritesOnly
                              ? (isAr
                                  ? 'لم تُضف قارئاً للمفضلة بعد\nاضغط على ★ بجانب أي قارئ لحفظه هنا'
                                  : 'No favorite reciters yet\nTap ★ beside any reciter to pin them here')
                              : (isAr
                                  ? 'لا توجد نتائج مطابقة للبحث'
                                  : 'No matching reciters found'),
                          textAlign: TextAlign.center,
                          style: TextStyle(color: palette.muted, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView(
                  controller: widget.scrollController,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  children: [
                    if (_showFavoritesOnly)
                      ...filtered.map(
                        (q) => _buildQariCard(
                          context,
                          q,
                          settings,
                          quran,
                          palette,
                          isAr,
                        ),
                      )
                    else
                      for (final entry in grouped.entries) ...[
                        _buildCategoryHeader(
                          entry.key,
                          entry.value.length,
                          palette,
                          isAr,
                          canCollapse: _selectedCategory == null &&
                              _query.trim().isEmpty,
                        ),
                        if (_selectedCategory != null ||
                            _query.trim().isNotEmpty ||
                            !_collapsedCategories.contains(entry.key))
                          ...entry.value.map(
                            (q) => _buildQariCard(
                              context,
                              q,
                              settings,
                              quran,
                              palette,
                              isAr,
                            ),
                          ),
                      ],
                  ],
                ),
        ),

        // Floating Bottom Preview Confirmation Bar
        if (previewingQari != null)
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              decoration: BoxDecoration(
                color: palette.card,
                border: Border(
                  top: BorderSide(color: palette.accent, width: 1.0),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.16),
                    blurRadius: 12,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.graphic_eq_rounded,
                    color: palette.primary,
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
                              ? 'معاينة الفاتحة بصوت:'
                              : 'Previewing Al-Fatihah:',
                          style: TextStyle(
                            fontSize: 10,
                            color: palette.muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          isAr ? previewingQari.nameAr : previewingQari.nameEn,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: palette.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: isAr ? 'إيقاف' : 'Stop',
                    onPressed: quran.stopAudio,
                    icon: Icon(
                      Icons.stop_circle_outlined,
                      color: palette.muted,
                    ),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.primary,
                      foregroundColor: palette.isDark
                          ? palette.primaryDark
                          : AppColors.pureWhite,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    onPressed: () => _selectQari(
                      context,
                      previewingQari,
                      settings,
                      quran,
                      isAr,
                    ),
                    child: Text(
                      isAr ? 'اعتماد هذا القارئ' : 'Select',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCategoryHeader(
    QariCategory category,
    int count,
    SakinaPalette palette,
    bool isAr, {
    required bool canCollapse,
  }) {
    final collapsed = canCollapse && _collapsedCategories.contains(category);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: canCollapse
          ? () {
              HapticFeedback.selectionClick();
              setState(() {
                if (!_collapsedCategories.remove(category)) {
                  _collapsedCategories.add(category);
                }
              });
            }
          : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: palette.softTint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                _categoryIcon(category),
                size: 18,
                color: palette.primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category.label(isArabic: isAr),
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: palette.primary,
                    ),
                  ),
                  Text(
                    category.subtitle(isArabic: isAr),
                    style: TextStyle(
                      fontSize: 11,
                      color: palette.muted,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: palette.pill.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                ArabicUtils.formatInt(count, arabic: isAr),
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: palette.primary,
                ),
              ),
            ),
            if (canCollapse) ...[
              const SizedBox(width: 4),
              Icon(
                collapsed
                    ? Icons.keyboard_arrow_down_rounded
                    : Icons.keyboard_arrow_up_rounded,
                color: palette.muted,
                size: 20,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildQariCard(
    BuildContext context,
    QariVoice q,
    SettingsProvider settings,
    QuranProvider quran,
    SakinaPalette palette,
    bool isAr,
  ) {
    final selected = q.id == settings.qari.id;
    final isFav = settings.isFavoriteQari(q.id);
    final isPreviewActive = quran.isQariPreviewActive(q.id);
    final isPreviewLoading = quran.isQariPreviewLoading(q.id);
    final isPreviewPlaying = quran.isQariPreviewPlaying(q.id);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SakinaCard(
        color: selected
            ? palette.pill.withValues(alpha: palette.isDark ? 0.55 : 0.65)
            : null,
        borderRadius: 16,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        onTap: () => _selectQari(context, q, settings, quran, isAr),
        child: Row(
          children: [
            // Leading non-destructive Al-Fatihah audition button
            Material(
              color: isPreviewActive ? palette.accent : palette.softTint,
              shape: CircleBorder(
                side: BorderSide(
                  color: isPreviewActive ? palette.accent : palette.border,
                  width: 0.9,
                ),
              ),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () {
                  HapticFeedback.lightImpact();
                  quran.toggleQariPreview(q);
                },
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: isPreviewLoading
                      ? Padding(
                          padding: const EdgeInsets.all(10),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: isPreviewActive
                                ? palette.primaryDark
                                : palette.primary,
                          ),
                        )
                      : Icon(
                          isPreviewPlaying
                              ? Icons.stop_rounded
                              : Icons.play_arrow_rounded,
                          size: 21,
                          color: isPreviewActive
                              ? palette.primaryDark
                              : palette.primary,
                        ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAr ? q.nameAr : q.nameEn,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.8,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                      color: palette.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    q.origin(isArabic: isAr),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.2,
                      color: palette.muted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 5,
                    runSpacing: 4,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: palette.surface,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          q.styleAr,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: palette.muted,
                          ),
                        ),
                      ),
                      if (isPreviewActive)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: palette.accent.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isAr ? 'يعمل الآن' : 'Playing',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: palette.primary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              tooltip: isAr ? 'إضافة للمفضلة' : 'Favorite',
              onPressed: () {
                HapticFeedback.selectionClick();
                settings.toggleFavoriteQari(q.id);
              },
              icon: Icon(
                isFav ? Icons.star_rounded : Icons.star_outline_rounded,
                color: isFav ? AppColors.mutedChampagneGold : palette.muted,
                size: 21,
              ),
            ),
            const SizedBox(width: 2),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: selected ? palette.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: selected ? palette.primary : palette.border,
                  width: 1,
                ),
              ),
              child: Text(
                selected
                    ? (isAr ? 'مُختار ✓' : 'Selected ✓')
                    : (isAr ? 'اختيار' : 'Select'),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: selected
                      ? (palette.isDark
                          ? palette.primaryDark
                          : AppColors.pureWhite)
                      : palette.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QariFilterChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final SakinaPalette palette;
  final VoidCallback onTap;

  const _QariFilterChip({
    required this.label,
    this.icon,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected
        ? (palette.isDark ? palette.primaryDark : AppColors.warmOffWhite)
        : palette.text;
    return ChoiceChip(
      avatar: icon != null ? Icon(icon, size: 15, color: fg) : null,
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: palette.primary,
      backgroundColor: palette.card,
      side: BorderSide(color: selected ? palette.primary : palette.border),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: fg,
      ),
      onSelected: (_) => onTap(),
    );
  }
}
