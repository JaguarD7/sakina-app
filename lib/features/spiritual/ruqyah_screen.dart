import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../core/widgets/share_card_sheet.dart';
import '../../data/repositories/ruqyah_repository.dart';
import '../../providers/settings_provider.dart';
import '../../providers/spiritual_provider.dart';

class RuqyahScreen extends StatefulWidget {
  const RuqyahScreen({super.key});

  @override
  State<RuqyahScreen> createState() => _RuqyahScreenState();
}

class _RuqyahScreenState extends State<RuqyahScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Widget _buildList(
    List<RuqyahItem> items,
    SpiritualProvider spiritual,
    bool isAr,
    bool isDark,
  ) {
    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final textColor = isDark ? AppColors.nightText : AppColors.darkCharcoal;
    final mutedColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
      itemCount: items.length,
      itemBuilder: (_, i) {
        final item = items[i];
        final cur = spiritual.ruqyahCountFor(item.id);
        final done = cur >= item.targetCount;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: SakinaCard(
            color: done
                ? (isDark
                    ? AppColors.nightChipSage
                    : AppColors.calmSageGreen.withValues(alpha: 0.1))
                : (isDark ? AppColors.nightCard : AppColors.softCardElevated),
            borderRadius: 20,
            padding: const EdgeInsets.all(16),
            onTap: () async {
              if (done) return;
              HapticFeedback.lightImpact();
              final finished =
                  await spiritual.incrementRuqyah(item.id, item.targetCount);
              if (finished) HapticFeedback.mediumImpact();
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isAr ? item.titleAr : item.titleEn,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: titleColor,
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => ShareCardSheet.show(
                        context,
                        badge: isAr ? 'الرقية الشرعية' : 'Ruqyah',
                        text: item.arabicText,
                        subtitle: '${item.titleAr} • ${item.reference}',
                      ),
                      icon: Icon(
                        Icons.share_outlined,
                        size: 18,
                        color: mutedColor,
                      ),
                    ),
                  ],
                ),
                Text(
                  item.reference,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.sandWarmGold,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                Directionality(
                  textDirection: TextDirection.rtl,
                  child: Text(
                    item.arabicText,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontFamily: item.isQuran ? 'KFGQPCHafs' : 'Amiri',
                      fontFamilyFallback: const ['Amiri'],
                      fontSize: 20,
                      height: 1.9,
                      color: done ? mutedColor : textColor,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      done
                          ? (isAr ? 'اكتمل بحمد الله' : 'Completed')
                          : (isAr ? 'اضغط على البطاقة للعدّ' : 'Tap to count'),
                      style: TextStyle(
                        fontSize: 11.5,
                        color: done ? AppColors.successEmerald : mutedColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: done
                            ? AppColors.successEmerald
                            : (isDark
                                ? AppColors.goldLight
                                : AppColors.deepForestOlive),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        '${ArabicUtils.formatInt(cur, arabic: isAr)} / ${ArabicUtils.formatInt(item.targetCount, arabic: isAr)}',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: (!done && isDark)
                              ? AppColors.deepForestOliveDark
                              : Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final spiritual = context.watch<SpiritualProvider>();
    final isAr = settings.isArabic;
    final isDark = settings.isDarkMode;
    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final mutedColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isAr ? 'الرقية الشرعية' : 'Ruqyah',
          style: TextStyle(
            fontFamily: 'Amiri',
            fontWeight: FontWeight.w700,
            color: titleColor,
          ),
        ),
        actions: [
          DarkModeToggleButton(
            isDark: isDark,
            tooltip: isAr ? 'الوضع الليلي' : 'Dark Mode',
            onToggle: settings.toggleDarkMode,
          ),
          IconButton(
            tooltip: isAr ? 'تصفير العداد' : 'Reset counts',
            onPressed: () {
              HapticFeedback.mediumImpact();
              spiritual.resetRuqyah();
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 4),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: isDark ? AppColors.nightCard : AppColors.softCardTint,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.goldHairline),
              ),
              child: TabBar(
                controller: _tabController,
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                indicator: BoxDecoration(
                  color:
                      isDark ? AppColors.goldLight : AppColors.deepForestOlive,
                  borderRadius: BorderRadius.circular(10),
                ),
                labelColor: isDark
                    ? AppColors.deepForestOliveDark
                    : AppColors.warmOffWhite,
                unselectedLabelColor: mutedColor,
                tabs: [
                  Tab(text: isAr ? 'من القرآن الكريم' : 'Quranic'),
                  Tab(text: isAr ? 'من السنة النبوية' : 'Prophetic Sunnah'),
                ],
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildList(RuqyahRepository.quranic, spiritual, isAr, isDark),
                _buildList(RuqyahRepository.prophetic, spiritual, isAr, isDark),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
