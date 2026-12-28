import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../core/widgets/share_card_sheet.dart';
import '../../data/repositories/hadith_repository.dart';
import '../../providers/settings_provider.dart';
import '../../providers/spiritual_provider.dart';

/// Authentic Prophetic Hadiths library with Daily Hadith hero card,
/// category filtering, diacritic-insensitive search, bookmarks, copy,
/// and luxury Share Card image export.
class HadithScreen extends StatefulWidget {
  const HadithScreen({super.key});

  @override
  State<HadithScreen> createState() => _HadithScreenState();
}

class _HadithScreenState extends State<HadithScreen> {
  final TextEditingController _searchController = TextEditingController();
  HadithCategory _category = HadithCategory.all;
  bool _favoritesOnly = false;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _copyHadith(HadithItem h, bool isAr) async {
    await Clipboard.setData(ClipboardData(text: h.shareText(isArabic: isAr)));
    HapticFeedback.lightImpact();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isAr ? 'تم نسخ الحديث الشريف' : 'Hadith copied'),
      ),
    );
  }

  void _shareHadith(HadithItem h, bool isAr) {
    HapticFeedback.lightImpact();
    ShareCardSheet.show(
      context,
      badge: isAr ? 'حديث نبوي شريف' : 'Prophetic Hadith',
      text: isAr ? '«${h.arabicText}»' : '«${h.arabicText}»\n\n"${h.englishText}"',
      subtitle: isAr
          ? '${h.narratorAr} • ${h.sourceAr}'
          : '${h.narratorEn} • ${h.sourceEn}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final spiritual = context.watch<SpiritualProvider>();
    final isAr = settings.isArabic;
    final isDark = settings.isDarkMode;

    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final textColor = isDark ? AppColors.nightText : AppColors.darkCharcoal;
    final mutedColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;
    final daily = HadithRepository.dailyHadith(DateTime.now());

    var filtered = HadithRepository.search(_query, category: _category);
    if (_favoritesOnly) {
      filtered =
          filtered.where((h) => spiritual.isHadithFavorite(h.id)).toList();
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isAr ? 'الأحاديث النبوية' : 'Prophetic Hadiths',
          style: TextStyle(
            fontFamily: 'Amiri',
            fontSize: 23,
            fontWeight: FontWeight.w700,
            color: titleColor,
          ),
        ),
        actions: [
          IconButton(
            tooltip: isAr ? 'المفضلة فقط' : 'Favorites Only',
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() => _favoritesOnly = !_favoritesOnly);
            },
            icon: Icon(
              _favoritesOnly
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              color: _favoritesOnly ? AppColors.sandWarmGold : titleColor,
            ),
          ),
          DarkModeToggleButton(
            isDark: isDark,
            tooltip: isAr ? 'الوضع الليلي' : 'Dark Mode',
            onToggle: settings.toggleDarkMode,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
        children: [
          // Featured Daily Hadith Hero Card
          SakinaCard(
            gradient: AppColors.heroGradient,
            showArabesque: true,
            borderRadius: 22,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.goldLight.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.goldLight.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.auto_awesome_rounded,
                            size: 13,
                            color: AppColors.goldLight,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            isAr ? 'حديث اليوم' : 'Hadith of the Day',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.goldLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Text(
                      isAr ? daily.sourceAr : daily.sourceEn,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.whiteMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '«${daily.arabicText}»',
                  style: const TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 20,
                    height: 1.75,
                    fontWeight: FontWeight.w700,
                    color: AppColors.pureWhite,
                  ),
                ),
                if (!isAr) ...[
                  const SizedBox(height: 8),
                  Text(
                    '"${daily.englishText}"',
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: AppColors.whiteMuted,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  isAr ? daily.narratorAr : daily.narratorEn,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.goldLight,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.mutedChampagneGold,
                          foregroundColor: AppColors.deepForestOliveDark,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        onPressed: () => _shareHadith(daily, isAr),
                        icon: const Icon(Icons.share_rounded, size: 17),
                        label: Text(
                          isAr ? 'إرسال بطاقة' : 'Share Card',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.goldLight,
                        side: BorderSide(
                          color: AppColors.goldLight.withValues(alpha: 0.55),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      onPressed: () => _copyHadith(daily, isAr),
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: Text(isAr ? 'نسخ' : 'Copy'),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Search Box
          TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _query = v),
            style: TextStyle(color: textColor, fontSize: 14),
            decoration: InputDecoration(
              hintText: isAr
                  ? 'ابحث في الأحاديث أو المصدر...'
                  : 'Search hadiths, topics, or source...',
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.sandWarmGold,
              ),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                      icon: const Icon(Icons.close_rounded, size: 18),
                    )
                  : null,
              filled: true,
              fillColor:
                  isDark ? AppColors.nightCard : AppColors.softCardElevated,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.goldHairline),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.goldHairline),
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Category Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: HadithCategory.values.map((cat) {
                final selected = _category == cat;
                return Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    showCheckmark: false,
                    selected: selected,
                    selectedColor: isDark
                        ? AppColors.goldLight
                        : AppColors.deepForestOlive,
                    backgroundColor: isDark
                        ? AppColors.nightCard
                        : AppColors.softCardElevated,
                    label: Text(
                      cat.label(isArabic: isAr),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? (isDark
                                ? AppColors.deepForestOliveDark
                                : AppColors.goldLight)
                            : textColor,
                      ),
                    ),
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      setState(() => _category = cat);
                    },
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 12),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              isAr
                  ? '${ArabicUtils.formatInt(filtered.length)} حديث صحيح وموثّق'
                  : '${filtered.length} verified authentic hadith(s)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: mutedColor,
              ),
            ),
          ),
          const SizedBox(height: 10),

          if (filtered.isEmpty)
            SakinaCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(
                    _favoritesOnly
                        ? Icons.bookmark_border_rounded
                        : Icons.search_off_rounded,
                    size: 40,
                    color: mutedColor.withValues(alpha: 0.7),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _favoritesOnly
                        ? (isAr
                            ? 'لا توجد أحاديث محفوظة في المفضلة بعد'
                            : 'No bookmarked hadiths yet')
                        : (isAr
                            ? 'لم يتم العثور على أحاديث مطابقة للبحث'
                            : 'No matching hadiths found'),
                    style: TextStyle(color: mutedColor, fontSize: 13.5),
                  ),
                ],
              ),
            )
          else
            for (final h in filtered)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _HadithCard(
                  hadith: h,
                  isFavorite: spiritual.isHadithFavorite(h.id),
                  isAr: isAr,
                  isDark: isDark,
                  onToggleFavorite: () {
                    HapticFeedback.selectionClick();
                    spiritual.toggleHadithFavorite(h.id);
                  },
                  onCopy: () => _copyHadith(h, isAr),
                  onShare: () => _shareHadith(h, isAr),
                ),
              ),
        ],
      ),
    );
  }
}

class _HadithCard extends StatelessWidget {
  final HadithItem hadith;
  final bool isFavorite;
  final bool isAr;
  final bool isDark;
  final VoidCallback onToggleFavorite;
  final VoidCallback onCopy;
  final VoidCallback onShare;

  const _HadithCard({
    required this.hadith,
    required this.isFavorite,
    required this.isAr,
    required this.isDark,
    required this.onToggleFavorite,
    required this.onCopy,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final textColor = isDark ? AppColors.nightText : AppColors.darkCharcoal;
    final mutedColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;

    return SakinaCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.softGoldTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  hadith.category.label(isArabic: isAr),
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: titleColor,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.successEmerald.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  isAr ? hadith.sourceAr : hadith.sourceEn,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.successEmerald,
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: isAr ? 'حفظ في المفضلة' : 'Bookmark',
                onPressed: onToggleFavorite,
                icon: Icon(
                  isFavorite
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: isFavorite ? AppColors.sandWarmGold : mutedColor,
                  size: 21,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '«${hadith.arabicText}»',
            style: TextStyle(
              fontFamily: 'Amiri',
              fontSize: 19.5,
              height: 1.75,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
          if (!isAr) ...[
            const SizedBox(height: 8),
            Text(
              '"${hadith.englishText}"',
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: mutedColor,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            isAr ? hadith.narratorAr : hadith.narratorEn,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.sandWarmGold,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            decoration: BoxDecoration(
              color: isDark ? AppColors.nightSurface : AppColors.softCardTint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.lightbulb_outline_rounded,
                  size: 16,
                  color: titleColor,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    isAr ? hadith.benefitAr : hadith.benefitEn,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.45,
                      color: textColor.withValues(alpha: 0.9),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: isDark
                        ? AppColors.goldLight
                        : AppColors.deepForestOlive,
                    foregroundColor: isDark
                        ? AppColors.deepForestOliveDark
                        : AppColors.goldLight,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    minimumSize: const Size(0, 36),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: onShare,
                  icon: const Icon(Icons.share_rounded, size: 16),
                  label: Text(
                    isAr ? 'إرسال / مشاركة بطاقة' : 'Share Card',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: titleColor,
                  side: const BorderSide(color: AppColors.goldHairline),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  minimumSize: const Size(0, 36),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: onCopy,
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: Text(
                  isAr ? 'نسخ' : 'Copy',
                  style: const TextStyle(fontSize: 12.5),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
