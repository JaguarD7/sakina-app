import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../data/models/athkar_models.dart';
import '../../data/repositories/athkar_repository.dart';
import '../../providers/athkar_provider.dart';
import '../../providers/settings_provider.dart';

class AthkarCategoryScreen extends StatefulWidget {
  final DhikrCategory category;

  const AthkarCategoryScreen({super.key, required this.category});

  @override
  State<AthkarCategoryScreen> createState() => _AthkarCategoryScreenState();
}

class _AthkarCategoryScreenState extends State<AthkarCategoryScreen> {
  final Set<String> _expandedIds = {};

  @override
  Widget build(BuildContext context) {
    final isAr = context.watch<SettingsProvider>().isArabic;
    final athkar = context.watch<AthkarProvider>();
    final items = AthkarRepository.itemsForCategory(widget.category.id);
    final pct = athkar.categoryPercent(widget.category.id);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.category.title(isArabic: isAr),
          style: const TextStyle(
            fontFamily: 'Amiri',
            fontSize: 24,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            tooltip: isAr ? 'إعادة تعيين العداد' : 'Reset category',
            onPressed: () {
              HapticFeedback.mediumImpact();
              athkar.resetCategory(widget.category.id);
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
            child: Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: athkar.categoryProgress(widget.category.id),
                      minHeight: 7,
                      backgroundColor:
                          AppColors.calmSageGreen.withValues(alpha: 0.16),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        pct == 100
                            ? AppColors.successEmerald
                            : AppColors.mutedChampagneGold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  isAr ? '${ArabicUtils.formatInt(pct)}٪' : '$pct%',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.deepForestOlive,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                final current = athkar.countFor(item.id);
                final done = current >= item.targetCount;
                final expanded = _expandedIds.contains(item.id);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: SakinaCard(
                    color: done
                        ? AppColors.calmSageGreen.withValues(alpha: 0.10)
                        : AppColors.softCardElevated,
                    borderRadius: 22,
                    padding: const EdgeInsets.all(16),
                    onTap: () async {
                      if (done) return;
                      HapticFeedback.lightImpact();
                      final completed = await athkar.incrementItem(item);
                      if (completed) {
                        HapticFeedback.mediumImpact();
                      }
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Reference badge + actions
                        Row(
                          children: [
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.softGoldTint,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  item.reference,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.deepForestOlive,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: () {
                                setState(() {
                                  if (expanded) {
                                    _expandedIds.remove(item.id);
                                  } else {
                                    _expandedIds.add(item.id);
                                  }
                                });
                              },
                              icon: Icon(
                                expanded
                                    ? Icons.expand_less_rounded
                                    : Icons.info_outline_rounded,
                                size: 19,
                                color: AppColors.mutedOlive,
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: () {
                                SharePlus.instance.share(
                                  ShareParams(
                                    text:
                                        '${item.arabicText}\n\n[${item.reference}]\nتطبيق سَكِينَة',
                                  ),
                                );
                              },
                              icon: const Icon(
                                Icons.share_outlined,
                                size: 18,
                                color: AppColors.mutedOlive,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Directionality(
                          textDirection: TextDirection.rtl,
                          child: Text(
                            item.arabicText,
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 21,
                              height: 1.95,
                              color: done
                                  ? AppColors.mutedOlive
                                  : AppColors.darkCharcoal,
                            ),
                          ),
                        ),
                        AnimatedCrossFade(
                          duration: const Duration(milliseconds: 220),
                          crossFadeState: expanded
                              ? CrossFadeState.showSecond
                              : CrossFadeState.showFirst,
                          firstChild: const SizedBox.shrink(),
                          secondChild: Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.softCardTint,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (item.virtue(isArabic: isAr).isNotEmpty) ...[
                                    Text(
                                      isAr ? 'الفضل:' : 'Virtue:',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.sandWarmGold,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      item.virtue(isArabic: isAr),
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.deepForestOlive,
                                        height: 1.5,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                  ],
                                  Directionality(
                                    textDirection: TextDirection.ltr,
                                    child: Text(
                                      item.englishText,
                                      style: const TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 12.5,
                                        color: AppColors.mutedOlive,
                                        height: 1.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        // Bottom counter bar
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                done
                                    ? (isAr ? 'اكتمل بحمد الله' : 'Completed')
                                    : (isAr
                                        ? 'اضغط على البطاقة للعدّ'
                                        : 'Tap card to count'),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: done
                                      ? AppColors.successEmerald
                                      : AppColors.mutedOlive,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 7),
                              decoration: BoxDecoration(
                                color: done
                                    ? AppColors.successEmerald
                                    : AppColors.deepForestOlive,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (done) ...[
                                    const Icon(
                                      Icons.check_rounded,
                                      size: 16,
                                      color: AppColors.pureWhite,
                                    ),
                                    const SizedBox(width: 4),
                                  ],
                                  Text(
                                    '${ArabicUtils.formatInt(current, arabic: isAr)} / ${ArabicUtils.formatInt(item.targetCount, arabic: isAr)}',
                                    style: const TextStyle(
                                      color: AppColors.pureWhite,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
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
