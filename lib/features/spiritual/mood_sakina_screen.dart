import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../core/widgets/share_card_sheet.dart';
import '../../data/repositories/mood_remedy_repository.dart';
import '../../providers/settings_provider.dart';

/// Sakina Heart ("سكينة القلب") — curated Quranic verses, Prophetic duas,
/// and interactive dhikr tailored to the user's current emotional state.
class MoodSakinaScreen extends StatefulWidget {
  const MoodSakinaScreen({super.key});

  @override
  State<MoodSakinaScreen> createState() => _MoodSakinaScreenState();
}

class _MoodSakinaScreenState extends State<MoodSakinaScreen> {
  String _selectedId = MoodRemedyRepository.all.first.id;
  final Map<String, int> _counts = {};

  IconData _iconFor(String name) {
    switch (name) {
      case 'air':
        return Icons.air_rounded;
      case 'water_drop':
        return Icons.water_drop_outlined;
      case 'wb_sunny':
        return Icons.wb_sunny_outlined;
      case 'bedtime':
        return Icons.bedtime_outlined;
      case 'shield':
        return Icons.shield_outlined;
      case 'explore':
        return Icons.explore_outlined;
      case 'spa':
        return Icons.spa_outlined;
      case 'volunteer_activism':
        return Icons.volunteer_activism_outlined;
      default:
        return Icons.favorite_outline_rounded;
    }
  }

  Future<void> _copyText(BuildContext context, String text, bool isAr) async {
    await Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.lightImpact();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(isAr ? 'تم النسخ بنجاح' : 'Copied to clipboard')),
    );
  }

  void _tapDhikr(MoodRemedy remedy, bool haptics) {
    final current = _counts[remedy.id] ?? 0;
    final next = current >= remedy.dhikrTarget ? 0 : current + 1;
    setState(() => _counts[remedy.id] = next);
    if (haptics) {
      if (next == remedy.dhikrTarget) {
        HapticFeedback.heavyImpact();
      } else {
        HapticFeedback.lightImpact();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final palette = context.palette;
    final isAr = settings.isArabic;
    final remedy = MoodRemedyRepository.byId(_selectedId);
    final accent = Color(remedy.accentHex);
    final currentCount = _counts[remedy.id] ?? 0;
    final progress = (currentCount / remedy.dhikrTarget).clamp(0.0, 1.0);
    final isDone = currentCount >= remedy.dhikrTarget;

    return Scaffold(
      backgroundColor: palette.bg,
      appBar: AppBar(
        backgroundColor: palette.isDark ? palette.card : palette.primary,
        foregroundColor: palette.accentLight,
        title: Text(
          isAr ? 'سكينة القلب' : 'Heart Serenity',
          style: TextStyle(
            fontFamily: isAr ? 'Amiri' : 'Inter',
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: palette.accentLight,
          ),
        ),
        actions: [
          DarkModeToggleButton(
            isDark: settings.isDarkMode,
            darkSurface: true,
            tooltip: isAr ? 'الوضع الليلي' : 'Dark Mode',
            onToggle: settings.toggleDarkMode,
          ),
          const SizedBox(width: 6),
          LanguageTogglePill(
            isArabic: isAr,
            darkSurface: true,
            onToggle: () => settings.setLanguage(isAr ? 'en' : 'ar'),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 32),
        children: [
          Text(
            isAr ? 'بماذا يشعر قلبك الآن؟' : 'How is your heart feeling?',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: palette.text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isAr
                ? 'اختر حالتك ليظهر لك علاج قلبي من القرآن والسنة الصحيحة'
                : 'Choose a feeling for authentic Quranic verses & Prophetic duas',
            style: TextStyle(fontSize: 12.5, color: palette.muted),
          ),
          const SizedBox(height: 14),

          // Mood selector chips grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 2.55,
            ),
            itemCount: MoodRemedyRepository.all.length,
            itemBuilder: (_, i) {
              final item = MoodRemedyRepository.all[i];
              final selected = item.id == _selectedId;
              final itemAccent = Color(item.accentHex);
              return Material(
                color: selected
                    ? itemAccent.withValues(alpha: palette.isDark ? 0.30 : 0.14)
                    : palette.card,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedId = item.id);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: selected ? itemAccent : palette.border,
                        width: selected ? 1.5 : 0.9,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: selected
                                ? itemAccent
                                : itemAccent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            _iconFor(item.iconName),
                            size: 18,
                            color: selected ? Colors.white : itemAccent,
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            item.title(isArabic: isAr),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: selected ? palette.text : palette.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 18),

          // Animated remedy deck
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: Column(
              key: ValueKey<String>(remedy.id),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Quranic Ayah Hero Card
                SakinaCard(
                  showArabesque: true,
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [
                      accent.withValues(alpha: palette.isDark ? 0.85 : 0.92),
                      palette.primaryDark,
                    ],
                  ),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              isAr ? 'آية للطمأنينة' : 'Comforting Ayah',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            tooltip: isAr ? 'مشاركة كبطاقة' : 'Share card',
                            onPressed: () => ShareCardSheet.show(
                              context,
                              text: '﴿${remedy.ayahAr}﴾',
                              subtitle: remedy.ayahRef(isArabic: isAr),
                              badge: remedy.title(isArabic: isAr),
                            ),
                            icon: const Icon(
                              Icons.ios_share_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Directionality(
                        textDirection: TextDirection.rtl,
                        child: Text(
                          '﴿${remedy.ayahAr}﴾',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'KFGQPCHafs',
                            fontFamilyFallback: ['Amiri'],
                            fontSize: 23,
                            height: 1.9,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        remedy.ayahRef(isArabic: isAr),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        remedy.subtitle(isArabic: isAr),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withValues(alpha: 0.72),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // 2. Prophetic Dua Card
                SakinaCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.auto_awesome_rounded,
                            color: palette.accent,
                            size: 18,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            isAr ? 'دعاء نبوي مأثور' : 'Authentic Prophetic Dua',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: palette.primary,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: palette.pill,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              remedy.duaSource(isArabic: isAr),
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: palette.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Directionality(
                        textDirection: isAr
                            ? TextDirection.rtl
                            : TextDirection.ltr,
                        child: Text(
                          remedy.dua(isArabic: isAr),
                          style: TextStyle(
                            fontFamily: isAr ? 'Amiri' : 'Inter',
                            fontSize: isAr ? 19 : 14.5,
                            height: isAr ? 1.85 : 1.55,
                            fontWeight: FontWeight.w600,
                            color: palette.text,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: palette.primary,
                                side: BorderSide(color: palette.border),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () => _copyText(
                                context,
                                '${remedy.dua(isArabic: isAr)}\n— ${remedy.duaSource(isArabic: isAr)}',
                                isAr,
                              ),
                              icon: const Icon(Icons.copy_rounded, size: 17),
                              label: Text(
                                isAr ? 'نسخ' : 'Copy',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: palette.primary,
                                foregroundColor: palette.isDark
                                    ? palette.primaryDark
                                    : Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () => ShareCardSheet.show(
                                context,
                                text: remedy.duaAr,
                                subtitle: remedy.duaSource(isArabic: isAr),
                                badge: remedy.title(isArabic: isAr),
                              ),
                              icon: const Icon(Icons.share_rounded, size: 17),
                              label: Text(
                                isAr ? 'مشاركة بطاقة' : 'Share Card',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // 3. Interactive Dhikr Tap Counter
                SakinaCard(
                  onTap: () => _tapDhikr(remedy, settings.tasbihHapticsEnabled),
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(
                            isDone
                                ? Icons.check_circle_rounded
                                : Icons.touch_app_rounded,
                            color: isDone ? accent : palette.accent,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isAr ? 'ورد الذكر السريع' : 'Quick Dhikr Counter',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: palette.primary,
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(() => _counts[remedy.id] = 0);
                            },
                            child: Text(
                              isAr ? 'تصفير' : 'Reset',
                              style: TextStyle(
                                fontSize: 12,
                                color: palette.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Directionality(
                        textDirection: TextDirection.rtl,
                        child: Text(
                          remedy.dhikrAr,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 20,
                            height: 1.7,
                            fontWeight: FontWeight.w700,
                            color: palette.text,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 8,
                          backgroundColor: palette.surface,
                          valueColor: AlwaysStoppedAnimation<Color>(accent),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${ArabicUtils.formatInt(currentCount, arabic: isAr)} / ${ArabicUtils.formatInt(remedy.dhikrTarget, arabic: isAr)}',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: isDone ? accent : palette.primary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            isDone
                                ? (isAr
                                    ? 'تقبّل الله منك'
                                    : 'May Allah accept it')
                                : (isAr ? 'اضغط للعدّ' : 'Tap to count'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: palette.muted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
