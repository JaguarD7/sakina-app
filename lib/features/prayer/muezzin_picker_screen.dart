import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../data/models/prayer_models.dart';
import '../../providers/adhan_audio_provider.dart';
import '../../providers/prayer_provider.dart';
import '../../providers/settings_provider.dart';

/// Organized, categorized, searchable directory of 20 authentic Muezzins
/// with dedicated Fajr Adhan toggle and 1-tap HQ audio preview.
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

  List<MuezzinVoice> _filteredVoices() {
    final norm = ArabicUtils.normalizeArabic(_query.trim());
    return MuezzinVoice.available.where((m) {
      if (_selectedCategory != null && m.category != _selectedCategory) {
        return false;
      }
      if (norm.isEmpty) return true;
      final hayAr = ArabicUtils.normalizeArabic('${m.nameAr} ${m.locationAr}');
      final hayEn = '${m.nameEn} ${m.locationEn}'.toLowerCase();
      return hayAr.contains(norm) || hayEn.contains(_query.trim().toLowerCase());
    }).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final prayer = context.watch<PrayerProvider>();
    final adhan = context.watch<AdhanAudioProvider>();
    final isAr = settings.isArabic;
    final isDark = settings.isDarkMode;

    final bg = isDark ? AppColors.nightBg : AppColors.warmOffWhite;
    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final textColor = isDark ? AppColors.nightText : AppColors.darkCharcoal;
    final mutedColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;
    final activeId =
        _selectingFajr ? settings.fajrMuezzin.id : settings.muezzin.id;

    final filtered = _filteredVoices();
    final grouped = <MuezzinCategory, List<MuezzinVoice>>{};
    for (final cat in MuezzinCategory.values) {
      final list = filtered.where((m) => m.category == cat).toList();
      if (list.isNotEmpty) {
        grouped[cat] = list;
      }
    }

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.nightCard : AppColors.deepForestOlive,
        foregroundColor: AppColors.warmOffWhite,
        title: Column(
          children: [
            Text(
              isAr ? 'قائمة المؤذّنين' : 'Muezzin Library',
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
                  ? '${ArabicUtils.formatInt(MuezzinVoice.available.length)} مؤذّناً مرتّبين حسب التصنيف'
                  : '${MuezzinVoice.available.length} authentic voices by category',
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
              icon: const Icon(
                Icons.stop_circle_rounded,
                color: AppColors.goldLight,
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Top control card: Fajr dedicated Adhan toggle & target switcher
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: SakinaCard(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              borderRadius: 18,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.wb_twilight_rounded,
                        color: AppColors.sandWarmGold,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isAr
                              ? 'أذان خاص لصلاة الفجر (الصلاة خير من النوم)'
                              : 'Dedicated Fajr Adhan (special call)',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: textColor,
                          ),
                        ),
                      ),
                      Switch.adaptive(
                        value: settings.useDedicatedFajrAdhan,
                        activeThumbColor: AppColors.goldLight,
                        onChanged: (val) async {
                          HapticFeedback.selectionClick();
                          await settings.setUseDedicatedFajrAdhan(val);
                          await prayer.onSettingsChanged();
                          if (!val && _selectingFajr && mounted) {
                            setState(() => _selectingFajr = false);
                          }
                        },
                      ),
                    ],
                  ),
                  if (settings.useDedicatedFajrAdhan) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: _TargetTabButton(
                            label: isAr
                                ? 'المؤذّن الرئيسي'
                                : 'Main Prayers',
                            subtitle: isAr
                                ? settings.muezzin.nameAr
                                : settings.muezzin.nameEn,
                            selected: !_selectingFajr,
                            isDark: isDark,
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
                        const SizedBox(width: 8),
                        Expanded(
                          child: _TargetTabButton(
                            label: isAr ? 'مؤذّن الفجر' : 'Fajr Adhan',
                            subtitle: isAr
                                ? settings.fajrMuezzin.nameAr
                                : settings.fajrMuezzin.nameEn,
                            selected: _selectingFajr,
                            isDark: isDark,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _selectingFajr = true;
                                _selectedCategory = MuezzinCategory.fajr;
                              });
                            },
                          ),
                        ),
                      ],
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
              style: TextStyle(color: textColor, fontSize: 14),
              decoration: InputDecoration(
                hintText: isAr
                    ? 'ابحث عن مؤذّن أو مسجد أو دولة...'
                    : 'Search muezzin, mosque, or country...',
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

          // Category filter chips
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _CategoryChip(
                  label: isAr
                      ? 'الكل (${ArabicUtils.formatInt(MuezzinVoice.available.length)})'
                      : 'All (${MuezzinVoice.available.length})',
                  selected: _selectedCategory == null,
                  isDark: isDark,
                  onTap: () => setState(() => _selectedCategory = null),
                ),
                ...MuezzinCategory.values.map((cat) {
                  final count = MuezzinVoice.byCategory(cat).length;
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(start: 8),
                    child: _CategoryChip(
                      label:
                          '${cat.shortLabel(isArabic: isAr)} (${ArabicUtils.formatInt(count, arabic: isAr)})',
                      selected: _selectedCategory == cat,
                      isDark: isDark,
                      onTap: () => setState(() => _selectedCategory = cat),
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

          // Categorized Muezzin list
          Expanded(
            child: grouped.isEmpty
                ? Center(
                    child: Text(
                      isAr
                          ? 'لا توجد نتائج مطابقة للبحث'
                          : 'No matching muezzins found',
                      style: TextStyle(color: mutedColor),
                    ),
                  )
                : ListView(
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
                                      : AppColors.pastelSage.withValues(alpha: 0.7),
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
                        ...entry.value.map((m) {
                          final selected = m.id == activeId;
                          final isThisActive = adhan.isMuezzinActive(m.id);
                          final isThisLoading =
                              adhan.playingMuezzin?.id == m.id &&
                                  adhan.isLoading;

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
                              onTap: () async {
                                HapticFeedback.selectionClick();
                                if (_selectingFajr) {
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
                                                ? 'تم تعيين مؤذّن الفجر: ${m.nameAr}'
                                                : 'تم تعيين المؤذّن: ${m.nameAr}')
                                            : (_selectingFajr
                                                ? 'Fajr Muezzin set: ${m.nameEn}'
                                                : 'Muezzin set: ${m.nameEn}'),
                                      ),
                                    ),
                                  );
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
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                m.label(isArabic: isAr),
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
                                            ),
                                            if (m.isFajrSpecial) ...[
                                              const SizedBox(width: 6),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                  vertical: 1.5,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: AppColors
                                                      .mutedChampagneGold
                                                      .withValues(alpha: 0.22),
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  isAr ? 'فجر' : 'Fajr',
                                                  style: const TextStyle(
                                                    fontSize: 9.5,
                                                    fontWeight: FontWeight.w800,
                                                    color:
                                                        AppColors.sandWarmGold,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          m.location(isArabic: isAr),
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
                                      backgroundColor: isThisActive
                                          ? AppColors.mutedChampagneGold
                                          : AppColors.softGoldTint,
                                    ),
                                    tooltip: isThisActive
                                        ? (isAr ? 'إيقاف' : 'Stop')
                                        : (isAr ? 'استماع' : 'Preview'),
                                    onPressed: () {
                                      HapticFeedback.lightImpact();
                                      adhan.togglePreview(m);
                                    },
                                    icon: isThisLoading
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: AppColors
                                                  .deepForestOliveDark,
                                            ),
                                          )
                                        : Icon(
                                            isThisActive
                                                ? Icons.stop_rounded
                                                : Icons.play_arrow_rounded,
                                            size: 20,
                                            color: isThisActive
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
      ),
    );
  }
}

class _TargetTabButton extends StatelessWidget {
  final String label;
  final String subtitle;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _TargetTabButton({
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeBg = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final activeFg =
        isDark ? AppColors.deepForestOliveDark : AppColors.warmOffWhite;
    final inactiveBg = isDark ? AppColors.nightSurface : AppColors.softCardTint;
    final inactiveFg = isDark ? AppColors.nightText : AppColors.deepForestOlive;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? activeBg : inactiveBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? activeBg : AppColors.goldHairline,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: selected ? activeFg : inactiveFg,
              ),
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                color: selected
                    ? activeFg.withValues(alpha: 0.85)
                    : (isDark ? AppColors.nightMuted : AppColors.mutedOlive),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: isDark ? AppColors.goldLight : AppColors.deepForestOlive,
      backgroundColor: isDark ? AppColors.nightCard : AppColors.softCardTint,
      side: const BorderSide(color: AppColors.goldHairline),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: selected
            ? (isDark ? AppColors.deepForestOliveDark : AppColors.warmOffWhite)
            : (isDark ? AppColors.nightText : AppColors.deepForestOlive),
      ),
      onSelected: (_) => onTap(),
    );
  }
}
