import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../data/models/prayer_models.dart';
import '../../providers/adhan_audio_provider.dart';
import '../../providers/prayer_provider.dart';
import '../../providers/settings_provider.dart';

/// Organized Voice Studio directory of 20 authentic Muezzins with:
/// - 2-tab Main / Fajr switcher + Active Voice Hero Card
/// - Arabic diacritic-insensitive search, Favorites filter, & category chips
/// - Collapsible category sections
/// - Clear separation between Play/Stop audition and explicit Select pill
/// - Bottom floating audition bar with 1-tap «اعتماد» confirmation
class MuezzinPickerScreen extends StatefulWidget {
  final bool initialSelectFajr;

  const MuezzinPickerScreen({super.key, this.initialSelectFajr = false});

  @override
  State<MuezzinPickerScreen> createState() => _MuezzinPickerScreenState();
}

class _MuezzinPickerScreenState extends State<MuezzinPickerScreen> {
  final TextEditingController _searchController = TextEditingController();
  late bool _selectingFajr;
  MuezzinCategory? _selectedCategory;
  bool _showFavoritesOnly = false;
  final Set<MuezzinCategory> _collapsedCategories = {};
  String _query = '';

  @override
  void initState() {
    super.initState();
    _selectingFajr = widget.initialSelectFajr;
    if (_selectingFajr) {
      _selectedCategory = MuezzinCategory.fajr;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  IconData _categoryIcon(MuezzinCategory category) {
    switch (category) {
      case MuezzinCategory.haramain:
        return Icons.mosque_rounded;
      case MuezzinCategory.gulf:
        return Icons.record_voice_over_rounded;
      case MuezzinCategory.egyptAndAqsa:
        return Icons.auto_awesome_rounded;
      case MuezzinCategory.fajr:
        return Icons.wb_twilight_rounded;
    }
  }

  List<MuezzinVoice> _filteredVoices(SettingsProvider settings) {
    final norm = ArabicUtils.normalizeArabic(_query.trim());
    final queryLower = _query.trim().toLowerCase();
    return MuezzinVoice.available.where((m) {
      if (_showFavoritesOnly && !settings.isFavoriteMuezzin(m.id)) {
        return false;
      }
      if (!_showFavoritesOnly &&
          _selectedCategory != null &&
          m.category != _selectedCategory) {
        return false;
      }
      if (norm.isEmpty) return true;
      final hayAr = ArabicUtils.normalizeArabic('${m.nameAr} ${m.locationAr}');
      final hayEn = '${m.nameEn} ${m.locationEn}'.toLowerCase();
      return hayAr.contains(norm) || hayEn.contains(queryLower);
    }).toList(growable: false);
  }

  Future<void> _selectMuezzin(
    BuildContext context,
    MuezzinVoice m,
    SettingsProvider settings,
    PrayerProvider prayer,
    bool isAr,
  ) async {
    HapticFeedback.selectionClick();
    if (_selectingFajr) {
      if (!settings.useDedicatedFajrAdhan) {
        await settings.setUseDedicatedFajrAdhan(true);
      }
      await settings.setFajrMuezzin(m.id);
    } else {
      await settings.setMuezzin(m.id);
    }
    await prayer.onSettingsChanged();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(
            isAr
                ? (_selectingFajr
                    ? 'تم اعتماد مؤذّن الفجر: ${m.nameAr}'
                    : 'تم اعتماد المؤذّن: ${m.nameAr}')
                : (_selectingFajr
                    ? 'Fajr Muezzin selected: ${m.nameEn}'
                    : 'Muezzin selected: ${m.nameEn}'),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final prayer = context.watch<PrayerProvider>();
    final adhan = context.watch<AdhanAudioProvider>();
    final palette = context.palette;
    final isAr = settings.isArabic;

    final activeMuezzin =
        _selectingFajr ? settings.fajrMuezzin : settings.muezzin;
    final activeId = activeMuezzin.id;
    final isHeroPlaying = adhan.isMuezzinActive(activeId);
    final isHeroLoading =
        adhan.playingMuezzin?.id == activeId && adhan.isLoading;

    final filtered = _filteredVoices(settings);
    final grouped = <MuezzinCategory, List<MuezzinVoice>>{};
    for (final cat in MuezzinCategory.values) {
      final list = filtered.where((m) => m.category == cat).toList();
      if (list.isNotEmpty) {
        grouped[cat] = list;
      }
    }

    final previewingOther = adhan.isActive &&
        adhan.playingMuezzin != null &&
        adhan.playingMuezzin!.id != activeId;

    return Scaffold(
      backgroundColor: palette.bg,
      appBar: AppBar(
        backgroundColor: palette.isDark ? palette.card : palette.primary,
        foregroundColor: AppColors.warmOffWhite,
        title: Column(
          children: [
            Text(
              isAr ? 'استوديو المؤذّنين' : 'Muezzin Voice Studio',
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
                  ? '${ArabicUtils.formatInt(MuezzinVoice.available.length)} مؤذّناً بجودة عالية وتعمل بدون نت'
                  : '${MuezzinVoice.available.length} authentic offline voices',
              style: TextStyle(
                fontSize: 11,
                color: AppColors.warmOffWhite.withValues(alpha: 0.78),
              ),
            ),
          ],
        ),
        actions: [
          if (adhan.isActive)
            IconButton(
              tooltip: isAr ? 'إيقاف المعاينة' : 'Stop preview',
              onPressed: adhan.stop,
              icon: Icon(
                Icons.stop_circle_rounded,
                color: palette.accentLight,
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Top Active Voice Studio Card
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: SakinaCard(
              gradient: palette.heroGradient,
              borderRadius: 20,
              padding: const EdgeInsets.all(12),
              showArabesque: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 2-Segment Main vs Fajr Mode Switcher
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.24),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _SegmentModeButton(
                            label: isAr ? 'أذان الصلوات' : 'Main Prayers',
                            icon: Icons.mosque_rounded,
                            selected: !_selectingFajr,
                            palette: palette,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _selectingFajr = false;
                                if (_selectedCategory == MuezzinCategory.fajr) {
                                  _selectedCategory = null;
                                }
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: _SegmentModeButton(
                            label: isAr ? 'أذان الفجر' : 'Fajr Adhan',
                            icon: Icons.wb_twilight_rounded,
                            selected: _selectingFajr,
                            palette: palette,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _selectingFajr = true;
                                _showFavoritesOnly = false;
                                _selectedCategory = MuezzinCategory.fajr;
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Currently Selected Hero Info + Play Button
                  Row(
                    children: [
                      Material(
                        color: isHeroPlaying
                            ? palette.accentLight
                            : Colors.white.withValues(alpha: 0.16),
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () {
                            HapticFeedback.lightImpact();
                            adhan.togglePreview(activeMuezzin);
                          },
                          child: SizedBox(
                            width: 44,
                            height: 44,
                            child: isHeroLoading
                                ? Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: isHeroPlaying
                                          ? palette.primaryDark
                                          : palette.accentLight,
                                    ),
                                  )
                                : Icon(
                                    isHeroPlaying
                                        ? Icons.stop_rounded
                                        : Icons.play_arrow_rounded,
                                    color: isHeroPlaying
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
                                    color: palette.accentLight
                                        .withValues(alpha: 0.22),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    isAr ? 'المختار حالياً' : 'Active Now',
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
                                    activeMuezzin.category
                                        .shortLabel(isArabic: isAr),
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
                              activeMuezzin.label(isArabic: isAr),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.pureWhite,
                              ),
                            ),
                            Text(
                              activeMuezzin.location(isArabic: isAr),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.warmOffWhite
                                    .withValues(alpha: 0.8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (_selectingFajr) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.auto_awesome_rounded,
                            size: 15,
                            color: palette.accentLight,
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              isAr
                                  ? 'تفعيل أذان خاص لصلاة الفجر'
                                  : 'Use dedicated Fajr Adhan',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.warmOffWhite,
                              ),
                            ),
                          ),
                          Switch.adaptive(
                            value: settings.useDedicatedFajrAdhan,
                            activeThumbColor: palette.accentLight,
                            onChanged: (val) async {
                              HapticFeedback.selectionClick();
                              await settings.setUseDedicatedFajrAdhan(val);
                              await prayer.onSettingsChanged();
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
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
                    ? 'ابحث عن مؤذّن أو مسجد أو دولة...'
                    : 'Search muezzin, mosque, or country...',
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

          // Filter Chips (All + Favorites + 4 categories)
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _FilterPillChip(
                  label: isAr
                      ? 'الكل (${ArabicUtils.formatInt(MuezzinVoice.available.length)})'
                      : 'All (${MuezzinVoice.available.length})',
                  selected: !_showFavoritesOnly && _selectedCategory == null,
                  palette: palette,
                  onTap: () => setState(() {
                    _showFavoritesOnly = false;
                    _selectedCategory = null;
                  }),
                ),
                const SizedBox(width: 8),
                _FilterPillChip(
                  icon: Icons.star_rounded,
                  label: isAr
                      ? 'المفضلة (${ArabicUtils.formatInt(settings.favoriteMuezzinIds.length)})'
                      : 'Favorites (${settings.favoriteMuezzinIds.length})',
                  selected: _showFavoritesOnly,
                  palette: palette,
                  onTap: () => setState(() {
                    _showFavoritesOnly = true;
                  }),
                ),
                ...MuezzinCategory.values.map((cat) {
                  final count = MuezzinVoice.byCategory(cat).length;
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(start: 8),
                    child: _FilterPillChip(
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

          if (adhan.error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                adhan.error!,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.warningAmber,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

          const SizedBox(height: 6),

          // Organized Voice List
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
                                    ? 'لم تُضف مؤذّناً للمفضلة بعد\nاضغط على ★ بجانب أي مؤذّن لحفظه هنا'
                                    : 'No favorite muezzins yet\nTap ★ beside any voice to pin it here')
                                : (isAr
                                    ? 'لا توجد نتائج مطابقة للبحث'
                                    : 'No matching muezzins found'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: palette.muted,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      16,
                      4,
                      16,
                      previewingOther ? 88 : 28,
                    ),
                    children: [
                      if (_showFavoritesOnly)
                        ...filtered.map(
                          (m) => _buildMuezzinCard(
                            context,
                            m,
                            settings,
                            prayer,
                            adhan,
                            palette,
                            isAr,
                            activeId,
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
                              (m) => _buildMuezzinCard(
                                context,
                                m,
                                settings,
                                prayer,
                                adhan,
                                palette,
                                isAr,
                                activeId,
                              ),
                            ),
                        ],
                    ],
                  ),
          ),

          // Bottom Audition Confirmation Bar when previewing a different voice
          if (previewingOther)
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
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 14,
                      offset: const Offset(0, -4),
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
                            isAr ? 'تستمع الآن إلى:' : 'Now previewing:',
                            style: TextStyle(
                              fontSize: 10,
                              color: palette.muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            adhan.playingMuezzin!.label(isArabic: isAr),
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
                      onPressed: adhan.stop,
                      icon: Icon(Icons.stop_circle_outlined, color: palette.muted),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: palette.primary,
                        foregroundColor: palette.isDark
                            ? palette.primaryDark
                            : AppColors.pureWhite,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                      ),
                      onPressed: () {
                        final m = adhan.playingMuezzin!;
                        _selectMuezzin(context, m, settings, prayer, isAr);
                      },
                      child: Text(
                        isAr ? 'اعتماد' : 'Select',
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
    );
  }

  Widget _buildCategoryHeader(
    MuezzinCategory category,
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

  Widget _buildMuezzinCard(
    BuildContext context,
    MuezzinVoice m,
    SettingsProvider settings,
    PrayerProvider prayer,
    AdhanAudioProvider adhan,
    SakinaPalette palette,
    bool isAr,
    String activeId,
  ) {
    final selected = m.id == activeId;
    final isFav = settings.isFavoriteMuezzin(m.id);
    final isThisActive = adhan.isMuezzinActive(m.id);
    final isThisLoading = adhan.playingMuezzin?.id == m.id && adhan.isLoading;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SakinaCard(
        color: selected
            ? palette.pill.withValues(alpha: palette.isDark ? 0.55 : 0.65)
            : null,
        borderRadius: 16,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        onTap: () => _selectMuezzin(context, m, settings, prayer, isAr),
        child: Row(
          children: [
            // Leading Play/Stop audition button (never changes selection)
            Material(
              color: isThisActive ? palette.accent : palette.softTint,
              shape: CircleBorder(
                side: BorderSide(
                  color: isThisActive ? palette.accent : palette.border,
                  width: 0.9,
                ),
              ),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () {
                  HapticFeedback.lightImpact();
                  adhan.togglePreview(m);
                },
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: isThisLoading
                      ? Padding(
                          padding: const EdgeInsets.all(10),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: isThisActive
                                ? palette.primaryDark
                                : palette.primary,
                          ),
                        )
                      : Icon(
                          isThisActive
                              ? Icons.stop_rounded
                              : Icons.play_arrow_rounded,
                          size: 21,
                          color: isThisActive
                              ? palette.primaryDark
                              : palette.primary,
                        ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            // Center Voice Info + Micro-Badges
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    m.label(isArabic: isAr),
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
                    m.location(isArabic: isAr),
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
                      _MiniTag(
                        label: isAr ? 'بدون نت' : 'Offline',
                        palette: palette,
                      ),
                      if (m.isFajrSpecial)
                        _MiniTag(
                          label: isAr ? 'فجر خاص' : 'Fajr Special',
                          palette: palette,
                          highlighted: true,
                        ),
                      if (isThisActive)
                        _MiniTag(
                          label: isAr ? 'يعمل الآن' : 'Playing',
                          palette: palette,
                          highlighted: true,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            // Favorite Star
            IconButton(
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              tooltip: isAr ? 'إضافة للمفضلة' : 'Favorite',
              onPressed: () {
                HapticFeedback.selectionClick();
                settings.toggleFavoriteMuezzin(m.id);
              },
              icon: Icon(
                isFav ? Icons.star_rounded : Icons.star_outline_rounded,
                color: isFav ? AppColors.mutedChampagneGold : palette.muted,
                size: 21,
              ),
            ),
            const SizedBox(width: 2),
            // Explicit Select Pill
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

class _SegmentModeButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final SakinaPalette palette;
  final VoidCallback onTap;

  const _SegmentModeButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: selected ? palette.accentLight : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? palette.primaryDark : AppColors.warmOffWhite,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: selected ? palette.primaryDark : AppColors.warmOffWhite,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterPillChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final SakinaPalette palette;
  final VoidCallback onTap;

  const _FilterPillChip({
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

class _MiniTag extends StatelessWidget {
  final String label;
  final SakinaPalette palette;
  final bool highlighted;

  const _MiniTag({
    required this.label,
    required this.palette,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
      decoration: BoxDecoration(
        color: highlighted
            ? palette.accent.withValues(alpha: 0.22)
            : palette.surface,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          color: highlighted ? palette.primary : palette.muted,
        ),
      ),
    );
  }
}
