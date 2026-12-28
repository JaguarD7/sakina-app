import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../providers/quran_provider.dart';
import '../../providers/settings_provider.dart';
import '../quran/qari_picker_screen.dart';

class OfflineQuranAudioScreen extends StatefulWidget {
  const OfflineQuranAudioScreen({super.key});

  @override
  State<OfflineQuranAudioScreen> createState() =>
      _OfflineQuranAudioScreenState();
}

class _OfflineQuranAudioScreenState extends State<OfflineQuranAudioScreen> {
  static const List<int> _featuredSurahs = [18, 67, 2, 36, 55, 56, 32];
  final TextEditingController _search = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<QuranProvider>().refreshDownloads();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _formatSize(int bytes) {
    if (bytes <= 0) return '0 MB';
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final quran = context.watch<QuranProvider>();
    final isAr = settings.isArabic;
    final isDark = settings.isDarkMode;
    final qari = settings.qari;

    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final textColor = isDark ? AppColors.nightText : AppColors.darkCharcoal;
    final mutedColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;

    final allSurahs = _query.trim().isEmpty
        ? quran.surahs
        : quran.searchSurahs(_query.trim());

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isAr ? 'التلاوات بدون إنترنت' : 'Offline Recitations',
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
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
        children: [
          if (!quran.supportsOfflineAudio) ...[
            SakinaCard(
              color: isDark ? AppColors.nightChipSand : AppColors.pastelSand,
              padding: const EdgeInsets.all(14),
              child: Text(
                isAr
                    ? 'تحميل السور للاستماع بدون إنترنت متاح على تطبيق الجوال (Android / iOS). في المتصفح يمكنك الاستماع مباشرة.'
                    : 'Offline Surah downloads are available on the mobile app (Android / iOS). Streaming is available directly in the browser.',
                style: TextStyle(fontSize: 12.5, color: textColor),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Active Qari Banner + Storage summary
          SakinaCard(
            gradient: AppColors.heroGradient,
            showArabesque: true,
            padding: const EdgeInsets.all(16),
            borderRadius: 20,
            onTap: () async {
              await Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const QariPickerScreen(),
                ),
              );
              if (mounted) await quran.refreshDownloads();
            },
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.record_voice_over_rounded,
                    color: AppColors.goldLight,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isAr ? qari.nameAr : qari.nameEn,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.pureWhite,
                        ),
                      ),
                      Text(
                        isAr
                            ? 'المحفوظ: ${ArabicUtils.formatInt(quran.downloadedSurahs.length)} سورة • ${_formatSize(quran.downloadedBytes)}'
                            : 'Saved: ${quran.downloadedSurahs.length} Surah(s) • ${_formatSize(quran.downloadedBytes)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.goldLight,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  isAr ? 'تغيير' : 'Change',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.goldLight,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Featured Quick Download Chips
          Text(
            isAr ? 'سور مختارة للتحميل السريع' : 'Quick Download Picks',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: titleColor,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _featuredSurahs.map((surahNumber) {
              final s = quran.surahByNumber(surahNumber);
              if (s == null) return const SizedBox.shrink();
              final downloaded = quran.isSurahDownloaded(surahNumber);
              final progress = quran.downloadProgressFor(surahNumber);
              return ActionChip(
                avatar: progress != null
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        downloaded
                            ? Icons.check_circle_rounded
                            : Icons.download_rounded,
                        size: 16,
                        color: downloaded
                            ? AppColors.successEmerald
                            : AppColors.sandWarmGold,
                      ),
                label: Text(
                  isAr ? s.cleanArabicName : s.englishName,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
                backgroundColor:
                    isDark ? AppColors.nightCard : AppColors.softCardElevated,
                side: const BorderSide(color: AppColors.goldHairline),
                onPressed: () {
                  HapticFeedback.lightImpact();
                  if (downloaded) {
                    quran.playSurah(s);
                  } else if (quran.supportsOfflineAudio) {
                    quran.downloadSurah(surahNumber);
                  } else {
                    quran.playSurah(s);
                  }
                },
              );
            }).toList(),
          ),

          const SizedBox(height: 16),

          // Search all 114 surahs
          TextField(
            controller: _search,
            onChanged: (v) => setState(() => _query = v),
            style: TextStyle(color: textColor),
            decoration: InputDecoration(
              hintText: isAr ? 'ابحث عن سورة...' : 'Search Surah...',
              prefixIcon: Icon(Icons.search_rounded, color: titleColor),
              filled: true,
              fillColor: isDark ? AppColors.nightCard : AppColors.softCardTint,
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
          const SizedBox(height: 10),

          SakinaCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: allSurahs.length,
              separatorBuilder: (_, _) =>
                  const Divider(indent: 16, endIndent: 16, height: 1),
              itemBuilder: (_, i) {
                final s = allSurahs[i];
                final downloaded = quran.isSurahDownloaded(s.number);
                final progress = quran.downloadProgressFor(s.number);
                final isPlaying = quran.isSurahPlaying(s.number);

                return ListTile(
                  leading: IconButton(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      quran.playSurah(s);
                    },
                    icon: Icon(
                      isPlaying
                          ? Icons.pause_circle_filled_rounded
                          : Icons.play_circle_outline_rounded,
                      color: isPlaying ? AppColors.mutedChampagneGold : titleColor,
                      size: 28,
                    ),
                  ),
                  title: Text(
                    isAr ? s.cleanArabicName : s.englishName,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                  subtitle: Text(
                    downloaded
                        ? (isAr ? 'متوفرة بدون إنترنت' : 'Available offline')
                        : '${ArabicUtils.formatInt(s.ayahs.length, arabic: isAr)} ${isAr ? 'آية' : 'Ayahs'}',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: downloaded ? AppColors.successEmerald : mutedColor,
                    ),
                  ),
                  trailing: progress != null
                      ? SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(
                            value: progress,
                            strokeWidth: 2.5,
                            color: AppColors.mutedChampagneGold,
                          ),
                        )
                      : (downloaded
                          ? IconButton(
                              tooltip: isAr ? 'حذف الملف' : 'Delete file',
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: AppColors.warningAmber,
                                size: 21,
                              ),
                              onPressed: () =>
                                  quran.deleteDownloadedSurah(s.number),
                            )
                          : (quran.supportsOfflineAudio
                              ? IconButton(
                                  tooltip: isAr ? 'تحميل' : 'Download',
                                  icon: Icon(
                                    Icons.download_for_offline_outlined,
                                    color: titleColor,
                                    size: 24,
                                  ),
                                  onPressed: () =>
                                      quran.downloadSurah(s.number),
                                )
                              : null)),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
