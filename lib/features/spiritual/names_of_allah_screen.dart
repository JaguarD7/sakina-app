import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../core/widgets/share_card_sheet.dart';
import '../../data/repositories/names_of_allah_repository.dart';
import '../../providers/settings_provider.dart';

class NamesOfAllahScreen extends StatefulWidget {
  const NamesOfAllahScreen({super.key});

  @override
  State<NamesOfAllahScreen> createState() => _NamesOfAllahScreenState();
}

class _NamesOfAllahScreenState extends State<NamesOfAllahScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _showNameDetail(AllahName item, bool isAr, bool isDark) {
    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final textColor = isDark ? AppColors.nightText : AppColors.darkCharcoal;
    final mutedColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;

    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          22,
          16,
          22,
          MediaQuery.of(ctx).padding.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.goldHairline,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              item.arabic,
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 40,
                fontWeight: FontWeight.w700,
                color: titleColor,
              ),
            ),
            Text(
              item.transliteration,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.sandWarmGold,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              isAr ? item.meaningAr : item.meaningEn,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, height: 1.6, color: textColor),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.softGoldTint,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.goldHairline, width: 0.8),
              ),
              child: Text(
                item.duaAr,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 18,
                  color: titleColor,
                  height: 1.6,
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor:
                      isDark ? AppColors.goldLight : AppColors.deepForestOlive,
                  foregroundColor: isDark
                      ? AppColors.deepForestOliveDark
                      : AppColors.goldLight,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () {
                  Navigator.of(ctx).pop();
                  ShareCardSheet.show(
                    context,
                    badge: isAr
                        ? 'أسماء الله الحسنى • ${ArabicUtils.formatInt(item.number)}'
                        : 'Names of Allah • ${item.number}',
                    text: '${item.arabic}\n${item.duaAr}',
                    subtitle: isAr ? item.meaningAr : item.meaningEn,
                  );
                },
                icon: const Icon(Icons.share_rounded, size: 18),
                label: Text(
                  isAr ? 'مشاركة كبطاقة فاخرة' : 'Share Card',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isAr ? item.meaningEn : item.meaningAr,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5, color: mutedColor),
            ),
          ],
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
    final items = NamesOfAllahRepository.search(_query);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isAr ? 'أسماء الله الحسنى' : '99 Names of Allah',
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
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 10),
            child: TextField(
              controller: _search,
              onChanged: (v) => setState(() => _query = v),
              style: TextStyle(
                color: isDark ? AppColors.nightText : AppColors.darkCharcoal,
              ),
              decoration: InputDecoration(
                hintText: isAr
                    ? 'ابحث عن اسم أو معنى...'
                    : 'Search name or meaning...',
                prefixIcon: Icon(Icons.search_rounded, color: titleColor),
                filled: true,
                fillColor:
                    isDark ? AppColors.nightCard : AppColors.softCardTint,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.goldHairline),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.goldHairline),
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
          Expanded(
            child: GridView.builder(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.24,
              ),
              itemCount: items.length,
              itemBuilder: (_, i) {
                final item = items[i];
                return SakinaCard(
                  padding: const EdgeInsets.all(12),
                  borderRadius: 18,
                  onTap: () => _showNameDetail(item, isAr, isDark),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Align(
                        alignment: AlignmentDirectional.topStart,
                        child: Text(
                          ArabicUtils.formatInt(item.number, arabic: isAr),
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.sandWarmGold,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        item.arabic,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: titleColor,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        isAr ? item.meaningAr : item.meaningEn,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 10.5, color: mutedColor),
                      ),
                      const Spacer(),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
