import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../providers/settings_provider.dart';
import '../theme/app_colors.dart';
import 'arabesque_painter.dart';

class _ShareTheme {
  final String id;
  final String nameAr;
  final String nameEn;
  final String? bgAsset;
  final List<Color> gradient;
  final Color textColor;
  final Color accentColor;

  const _ShareTheme({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    this.bgAsset,
    required this.gradient,
    required this.textColor,
    required this.accentColor,
  });

  static const List<_ShareTheme> all = [
    _ShareTheme(
      id: 'emerald',
      nameAr: 'زمرد',
      nameEn: 'Emerald',
      gradient: [Color(0xFF284C36), Color(0xFF1A3324), Color(0xFF0E1D14)],
      textColor: AppColors.warmOffWhite,
      accentColor: AppColors.goldLight,
    ),
    _ShareTheme(
      id: 'velvet',
      nameAr: 'مخمل داكن',
      nameEn: 'Night Gold',
      gradient: [Color(0xFF151E19), Color(0xFF0E1511), Color(0xFF070C09)],
      textColor: Color(0xFFF7F2E7),
      accentColor: Color(0xFFE6C868),
    ),
    _ShareTheme(
      id: 'mosque',
      nameAr: 'أقواس الفجر',
      nameEn: 'Dawn Mosque',
      bgAsset: 'assets/images/hero_haram_dawn.jpg',
      gradient: [Color(0xB30F2117), Color(0xC9102016), Color(0xE80A160F)],
      textColor: AppColors.pureWhite,
      accentColor: AppColors.goldLight,
    ),
    _ShareTheme(
      id: 'sunrise',
      nameAr: 'شروق الصحراء',
      nameEn: 'Sunrise',
      bgAsset: 'assets/images/card_morning_athkar.jpg',
      gradient: [Color(0x991C221A), Color(0xB8182019), Color(0xE80F1711)],
      textColor: AppColors.pureWhite,
      accentColor: Color(0xFFF2D27B),
    ),
  ];
}

/// Interactive bottom-sheet studio rendering luxury Story (9:16) or Square (1:1)
/// shareable PNG cards for Quran Ayahs, Athkar, Names of Allah, and Ruqyah.
class ShareCardSheet extends StatefulWidget {
  final String text;
  final String subtitle;
  final String? badge;

  const ShareCardSheet({
    super.key,
    required this.text,
    required this.subtitle,
    this.badge,
  });

  static Future<void> show(
    BuildContext context, {
    required String text,
    required String subtitle,
    String? badge,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ShareCardSheet(
        text: text,
        subtitle: subtitle,
        badge: badge,
      ),
    );
  }

  @override
  State<ShareCardSheet> createState() => _ShareCardSheetState();
}

class _ShareCardSheetState extends State<ShareCardSheet> {
  final GlobalKey _boundaryKey = GlobalKey();
  int _themeIndex = 0;
  bool _isStory = false;
  bool _isExporting = false;

  _ShareTheme get _theme => _ShareTheme.all[_themeIndex];

  Future<void> _shareAsImage(bool isAr) async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      HapticFeedback.mediumImpact();
      await Future<void>.delayed(const Duration(milliseconds: 40));
      final boundary = _boundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('boundary unavailable');
      }
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw StateError('png encoding failed');
      }
      final bytes = byteData.buffer.asUint8List();
      final xfile = XFile.fromData(
        bytes,
        mimeType: 'image/png',
        name: 'sakina_card.png',
      );
      await SharePlus.instance.share(
        ShareParams(
          files: [xfile],
          text: '${widget.subtitle}\nسكينة • Sakina',
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'تعذّر حفظ الصورة — سيتم المشاركة كنص'
                : 'Could not export image — sharing as text',
          ),
        ),
      );
      await _shareAsText();
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _shareAsText() async {
    final badgeLine = widget.badge != null ? '${widget.badge}\n' : '';
    await SharePlus.instance.share(
      ShareParams(
        text: '$badgeLine${widget.text}\n— ${widget.subtitle}\nتطبيق سَكِينَة',
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final isAr = settings.isArabic;
    final isDark = settings.isDarkMode;
    final sheetBg =
        isDark ? AppColors.nightCardElevated : AppColors.warmOffWhite;
    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final mutedColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;
    final theme = _theme;

    return Container(
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: const Border(
          top: BorderSide(color: AppColors.goldHairline, width: 1.0),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        18,
        10,
        18,
        MediaQuery.of(context).padding.bottom + 18,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.goldHairline,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  isAr ? 'مشاركة كبطاقة فاخرة' : 'Share Luxury Card',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: titleColor,
                  ),
                ),
                const Spacer(),
                ChoiceChip(
                  visualDensity: VisualDensity.compact,
                  showCheckmark: false,
                  label: Text(isAr ? 'مربع' : '1:1'),
                  selected: !_isStory,
                  selectedColor:
                      isDark ? AppColors.goldLight : AppColors.deepForestOlive,
                  labelStyle: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: !_isStory
                        ? (isDark
                            ? AppColors.deepForestOliveDark
                            : AppColors.goldLight)
                        : mutedColor,
                  ),
                  onSelected: (_) => setState(() => _isStory = false),
                ),
                const SizedBox(width: 6),
                ChoiceChip(
                  visualDensity: VisualDensity.compact,
                  showCheckmark: false,
                  label: Text(isAr ? 'ستوري' : '9:16'),
                  selected: _isStory,
                  selectedColor:
                      isDark ? AppColors.goldLight : AppColors.deepForestOlive,
                  labelStyle: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: _isStory
                        ? (isDark
                            ? AppColors.deepForestOliveDark
                            : AppColors.goldLight)
                        : mutedColor,
                  ),
                  onSelected: (_) => setState(() => _isStory = true),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Live Exportable Card Preview
            Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: _isStory ? 235 : 320,
                ),
                child: AspectRatio(
                  aspectRatio: _isStory ? 9 / 16 : 1,
                  child: RepaintBoundary(
                    key: _boundaryKey,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (theme.bgAsset != null)
                            Image.asset(
                              theme.bgAsset!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const SizedBox.shrink(),
                            ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topRight,
                                end: Alignment.bottomLeft,
                                colors: theme.gradient,
                              ),
                            ),
                          ),
                          const Positioned.fill(
                            child: CustomPaint(
                              painter: ArabesquePatternPainter(
                                color: Color(0x14D4AF37),
                                cellSize: 52,
                              ),
                            ),
                          ),
                          Container(
                            margin: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: theme.accentColor.withValues(alpha: 0.55),
                                width: 1.0,
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 16,
                            ),
                            child: Column(
                              children: [
                                if (widget.badge != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: theme.accentColor
                                          .withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: theme.accentColor
                                            .withValues(alpha: 0.45),
                                        width: 0.7,
                                      ),
                                    ),
                                    child: Text(
                                      widget.badge!,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: theme.accentColor,
                                      ),
                                    ),
                                  ),
                                const Spacer(),
                                Directionality(
                                  textDirection: TextDirection.rtl,
                                  child: Text(
                                    widget.text,
                                    textAlign: TextAlign.center,
                                    maxLines: _isStory ? 9 : 6,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: 'Amiri',
                                      fontFamilyFallback: const ['KFGQPCHafs'],
                                      fontSize: widget.text.length > 180
                                          ? 14
                                          : (widget.text.length > 90 ? 17 : 21),
                                      height: 1.75,
                                      fontWeight: FontWeight.w700,
                                      color: theme.textColor,
                                      shadows: const [
                                        Shadow(
                                          color: Color(0x66000000),
                                          blurRadius: 6,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  widget.subtitle,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: theme.accentColor,
                                  ),
                                ),
                                const Spacer(),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 18,
                                      height: 1,
                                      color: theme.accentColor
                                          .withValues(alpha: 0.5),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'سَكِينَة • Sakina',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: theme.textColor
                                            .withValues(alpha: 0.85),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      width: 18,
                                      height: 1,
                                      color: theme.accentColor
                                          .withValues(alpha: 0.5),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 14),

            // 4 Theme Swatches
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_ShareTheme.all.length, (i) {
                final t = _ShareTheme.all[i];
                final selected = i == _themeIndex;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    showCheckmark: false,
                    label: Text(
                      isAr ? t.nameAr : t.nameEn,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? (isDark
                                ? AppColors.deepForestOliveDark
                                : AppColors.goldLight)
                            : titleColor,
                      ),
                    ),
                    selected: selected,
                    selectedColor: isDark
                        ? AppColors.goldLight
                        : AppColors.deepForestOlive,
                    onSelected: (_) => setState(() => _themeIndex = i),
                  ),
                );
              }),
            ),

            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: titleColor,
                      side: const BorderSide(color: AppColors.sandWarmGold),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _isExporting ? null : _shareAsText,
                    icon: const Icon(Icons.text_fields_rounded, size: 18),
                    label: Text(
                      isAr ? 'مشاركة نص' : 'Text',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: isDark
                          ? AppColors.goldLight
                          : AppColors.deepForestOlive,
                      foregroundColor: isDark
                          ? AppColors.deepForestOliveDark
                          : AppColors.goldLight,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed:
                        _isExporting ? null : () => _shareAsImage(isAr),
                    icon: _isExporting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.image_outlined, size: 19),
                    label: Text(
                      isAr ? 'مشاركة كصورة فاخرة' : 'Share as Image',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
