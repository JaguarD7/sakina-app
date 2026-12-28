import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../core/widgets/share_card_sheet.dart';
import '../../providers/settings_provider.dart';
import '../../providers/spiritual_provider.dart';

/// Women's Companion ("رفيقة المسلمة") — 100% private, on-device tracker
/// for exempt days worship checklist, Qada fasts, curated duas, and Rose theme.
class WomensCompanionScreen extends StatelessWidget {
  const WomensCompanionScreen({super.key});

  static const List<({String id, String ar, String en, IconData icon})>
      _exemptItems = [
    (
      id: 'athkar',
      ar: 'أذكار الصباح والمساء',
      en: 'Morning & evening Athkar',
      icon: Icons.wb_twilight_rounded,
    ),
    (
      id: 'istighfar',
      ar: 'الاستغفار (١٠٠ مرة)',
      en: 'Istighfar (100 times)',
      icon: Icons.spa_outlined,
    ),
    (
      id: 'quran_listen',
      ar: 'الاستماع لتلاوة القرآن',
      en: 'Listen to Quran recitation',
      icon: Icons.headphones_rounded,
    ),
    (
      id: 'salawat',
      ar: 'الصلاة على النبي ﷺ',
      en: 'Salawat upon the Prophet ﷺ',
      icon: Icons.auto_awesome_rounded,
    ),
    (
      id: 'dua',
      ar: 'الدعاء والمناجاة',
      en: 'Heartfelt personal dua',
      icon: Icons.volunteer_activism_outlined,
    ),
    (
      id: 'sadaqah',
      ar: 'صدقة أو كلمة طيبة',
      en: 'Charity or a kind word',
      icon: Icons.favorite_outline_rounded,
    ),
  ];

  static const List<({String textAr, String refAr, String refEn})> _duas = [
    (
      textAr:
          'رَبَّنَا هَبْ لَنَا مِنْ أَزْوَٰجِنَا وَذُرِّيَّـٰتِنَا قُرَّةَ أَعْيُنٍ وَٱجْعَلْنَا لِلْمُتَّقِينَ إِمَامًا',
      refAr: 'سورة الفرقان • ٧٤',
      refEn: 'Surah Al-Furqan • 25:74',
    ),
    (
      textAr:
          'رَبِّ ٱجْعَلْنِى مُقِيمَ ٱلصَّلَوٰةِ وَمِن ذُرِّيَّتِى ۚ رَبَّنَا وَتَقَبَّلْ دُعَآءِ',
      refAr: 'سورة إبراهيم • ٤٠',
      refEn: 'Surah Ibrahim • 14:40',
    ),
    (
      textAr:
          'اللهم إني أسألك العفو والعافية في الدنيا والآخرة، اللهم إني أسألك العفو والعافية في ديني ودنياي وأهلي ومالي',
      refAr: 'رواه أبو داود وابن ماجه',
      refEn: 'Abi Dawud & Ibn Majah',
    ),
    (
      textAr: 'اللهم إني أسألك الهدى والتقى والعفاف والغنى',
      refAr: 'رواه مسلم',
      refEn: 'Sahih Muslim',
    ),
    (
      textAr:
          'رَبَّنَآ ءَاتِنَا فِى ٱلدُّنْيَا حَسَنَةً وَفِى ٱلْـَٔاخِرَةِ حَسَنَةً وَقِنَا عَذَابَ ٱلنَّارِ',
      refAr: 'سورة البقرة • ٢٠١',
      refEn: 'Surah Al-Baqarah • 2:201',
    ),
  ];

  Future<void> _copy(BuildContext context, String text, bool isAr) async {
    await Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.lightImpact();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(isAr ? 'تم نسخ الدعاء' : 'Dua copied')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final spiritual = context.watch<SpiritualProvider>();
    final palette = context.palette;
    final isAr = settings.isArabic;

    final owed = spiritual.qadaFastsOwed;
    final completed = spiritual.qadaFastsCompleted;
    final remaining = spiritual.qadaFastsRemaining;
    final qadaProgress = owed > 0 ? (completed / owed).clamp(0.0, 1.0) : 0.0;
    final doneCount = spiritual.exemptWorshipDoneCount;
    final isRose = settings.themeStyle == AppThemeStyle.rose;

    return Scaffold(
      backgroundColor: palette.bg,
      appBar: AppBar(
        backgroundColor: palette.isDark ? palette.card : palette.primary,
        foregroundColor: palette.accentLight,
        title: Text(
          isAr ? 'رفيقة المسلمة' : 'Muslimah Companion',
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
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 36),
        children: [
          // Privacy banner pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: palette.pill,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: palette.border, width: 0.9),
            ),
            child: Row(
              children: [
                Icon(Icons.lock_outline_rounded, size: 18, color: palette.primary),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    isAr
                        ? 'خصوصية تامة ١٠٠٪ • جميع بياناتك محفوظة على جهازك فقط ولا تُرسل لأي خادم'
                        : '100% private • All data stays strictly on your device',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: palette.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Quick Rose theme card
          SakinaCard(
            showArabesque: true,
            gradient: const LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [Color(0xFF8E3B5A), Color(0xFF5A2036)],
            ),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.palette_outlined,
                    color: Color(0xFFF6C8D6),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isAr ? 'ثيم البنات الوردي الناعم' : 'Blossom Rose Theme',
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        isAr
                            ? 'ألوان وردية لؤلؤية وذهب وردي هادئ ومريح للعين'
                            : 'Soft blush pearl & calming rose gold palette',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Colors.white.withValues(alpha: 0.82),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFF6C8D6),
                    foregroundColor: const Color(0xFF4E1B2E),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    settings.setThemeStyle(AppThemeStyle.rose);
                  },
                  child: Text(
                    isRose
                        ? (isAr ? 'مفعّل ✓' : 'Active ✓')
                        : (isAr ? 'تطبيق' : 'Apply'),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // 1. Exempt days mode + worship checklist
          SakinaCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    isAr ? 'وضع أيام العذر الشرعي' : 'Exempt-Days Companion Mode',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: palette.text,
                    ),
                  ),
                  subtitle: Text(
                    isAr
                        ? 'يحافظ على صلتك بالله بالذكر والاستماع والدعاء كل يوم'
                        : 'Stay connected through dhikr, listening & daily dua',
                    style: TextStyle(fontSize: 12, color: palette.muted),
                  ),
                  activeThumbColor: palette.accent,
                  value: spiritual.exemptModeEnabled,
                  onChanged: (v) {
                    HapticFeedback.selectionClick();
                    spiritual.setExemptMode(v);
                  },
                ),
                const Divider(),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(
                      isAr ? 'ورد العبادات البديلة اليوم' : 'Daily Worship Checklist',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: palette.primary,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: palette.pill,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${ArabicUtils.formatInt(doneCount, arabic: isAr)} / ${ArabicUtils.formatInt(_exemptItems.length, arabic: isAr)}',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: palette.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: doneCount / _exemptItems.length,
                    minHeight: 7,
                    backgroundColor: palette.surface,
                    valueColor: AlwaysStoppedAnimation<Color>(palette.accent),
                  ),
                ),
                const SizedBox(height: 8),
                for (final item in _exemptItems)
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    activeColor: palette.primary,
                    value: spiritual.isExemptWorshipDone(item.id),
                    onChanged: (_) {
                      HapticFeedback.selectionClick();
                      spiritual.toggleExemptWorshipItem(item.id);
                    },
                    secondary: Icon(item.icon, size: 19, color: palette.accent),
                    title: Text(
                      isAr ? item.ar : item.en,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: palette.text,
                        decoration: spiritual.isExemptWorshipDone(item.id)
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // 2. Qada Fasts Tracker
          SakinaCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.nights_stay_outlined, color: palette.primary),
                    const SizedBox(width: 8),
                    Text(
                      isAr ? 'متتبع قضاء الصيام' : 'Qada Fasts Tracker',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: palette.text,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: owed == 0 && completed == 0
                          ? null
                          : () {
                              HapticFeedback.selectionClick();
                              spiritual.resetQadaTracker();
                            },
                      child: Text(
                        isAr ? 'إعادة ضبط' : 'Reset',
                        style: TextStyle(fontSize: 12, color: palette.muted),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    SizedBox(
                      width: 86,
                      height: 86,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox.expand(
                            child: CircularProgressIndicator(
                              value: qadaProgress,
                              strokeWidth: 8,
                              backgroundColor: palette.surface,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(palette.accent),
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                ArabicUtils.formatInt(remaining, arabic: isAr),
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: palette.primary,
                                ),
                              ),
                              Text(
                                isAr ? 'متبقٍ' : 'left',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: palette.muted,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        children: [
                          _StepperRow(
                            label: isAr ? 'الأيام المطلوبة' : 'Days owed',
                            value: ArabicUtils.formatInt(owed, arabic: isAr),
                            onMinus: owed > 0
                                ? () {
                                    HapticFeedback.selectionClick();
                                    spiritual.setQadaFastsOwed(owed - 1);
                                  }
                                : null,
                            onPlus: () {
                              HapticFeedback.selectionClick();
                              spiritual.setQadaFastsOwed(owed + 1);
                            },
                          ),
                          const SizedBox(height: 10),
                          _StepperRow(
                            label: isAr ? 'تم قضاؤها' : 'Completed',
                            value:
                                ArabicUtils.formatInt(completed, arabic: isAr),
                            onMinus: completed > 0
                                ? () {
                                    HapticFeedback.selectionClick();
                                    spiritual.decrementQadaCompleted();
                                  }
                                : null,
                            onPlus: completed < owed
                                ? () {
                                    HapticFeedback.selectionClick();
                                    spiritual.incrementQadaCompleted();
                                  }
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // 3. Curated Authentic Duas
          Text(
            isAr ? 'أدعية مباركة للأسرة والسكينة' : 'Blessed Duas for Serenity',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: palette.primary,
            ),
          ),
          const SizedBox(height: 8),
          for (final d in _duas) ...[
            SakinaCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: Text(
                      d.textAr,
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontFamilyFallback: const ['KFGQPCHafs'],
                        fontSize: 19,
                        height: 1.85,
                        fontWeight: FontWeight.w700,
                        color: palette.text,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        isAr ? d.refAr : d.refEn,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: palette.accent,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: isAr ? 'نسخ' : 'Copy',
                        onPressed: () => _copy(
                          context,
                          '${d.textAr}\n— ${isAr ? d.refAr : d.refEn}',
                          isAr,
                        ),
                        icon: Icon(
                          Icons.copy_rounded,
                          size: 18,
                          color: palette.muted,
                        ),
                      ),
                      IconButton(
                        tooltip: isAr ? 'مشاركة بطاقة' : 'Share card',
                        onPressed: () => ShareCardSheet.show(
                          context,
                          text: d.textAr,
                          subtitle: isAr ? d.refAr : d.refEn,
                          badge: isAr ? 'رفيقة المسلمة' : 'Muslimah Companion',
                        ),
                        icon: Icon(
                          Icons.ios_share_rounded,
                          size: 18,
                          color: palette.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _StepperRow extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  const _StepperRow({
    required this.label,
    required this.value,
    required this.onMinus,
    required this.onPlus,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: palette.text,
            ),
          ),
        ),
        IconButton.filledTonal(
          style: IconButton.styleFrom(
            backgroundColor: palette.surface,
            minimumSize: const Size(32, 32),
            padding: EdgeInsets.zero,
          ),
          onPressed: onMinus,
          icon: Icon(Icons.remove_rounded, size: 17, color: palette.primary),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: palette.primary,
            ),
          ),
        ),
        IconButton.filledTonal(
          style: IconButton.styleFrom(
            backgroundColor: palette.pill,
            minimumSize: const Size(32, 32),
            padding: EdgeInsets.zero,
          ),
          onPressed: onPlus,
          icon: Icon(Icons.add_rounded, size: 17, color: palette.primary),
        ),
      ],
    );
  }
}
