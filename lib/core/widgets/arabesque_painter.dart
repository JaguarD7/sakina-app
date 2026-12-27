import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Subtle tiled 8-point Islamic geometric star pattern for hero cards and banners.
class ArabesquePatternPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double cellSize;

  const ArabesquePatternPainter({
    this.color = const Color(0x18D4AF37),
    this.strokeWidth = 0.85,
    this.cellSize = 56,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final cols = (size.width / cellSize).ceil() + 1;
    final rows = (size.height / cellSize).ceil() + 1;
    final rOuter = cellSize * 0.42;
    final rInner = cellSize * 0.19;

    for (int row = 0; row <= rows; row++) {
      for (int col = 0; col <= cols; col++) {
        final cx = col * cellSize + (row.isOdd ? cellSize / 2 : 0);
        final cy = row * cellSize;
        final path = Path();
        for (int i = 0; i < 16; i++) {
          final angle = (math.pi / 8) * i;
          final r = i.isEven ? rOuter : rInner;
          final x = cx + math.cos(angle) * r;
          final y = cy + math.sin(angle) * r;
          if (i == 0) {
            path.moveTo(x, y);
          } else {
            path.lineTo(x, y);
          }
        }
        path.close();
        canvas.drawPath(path, paint);
        canvas.drawCircle(Offset(cx, cy), rInner * 0.45, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant ArabesquePatternPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.cellSize != cellSize;
}

/// Intricate 12-fold blooming Islamic geometric mandala for the luxury splash sequence.
class IslamicMandalaPainter extends CustomPainter {
  final double progress;
  final Color primaryGold;
  final Color secondaryOlive;

  const IslamicMandalaPainter({
    required this.progress,
    this.primaryGold = AppColors.sandWarmGold,
    this.secondaryOlive = AppColors.calmSageGreen,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = math.min(size.width, size.height) * 0.48 * progress.clamp(0.0, 1.0);
    if (maxR <= 2) return;

    final goldPaint = Paint()
      ..color = primaryGold.withValues(alpha: 0.55 * progress.clamp(0.0, 1.0))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;

    final thinGold = Paint()
      ..color = primaryGold.withValues(alpha: 0.24 * progress.clamp(0.0, 1.0))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85;

    final oliveFill = Paint()
      ..color = secondaryOlive.withValues(alpha: 0.14 * progress.clamp(0.0, 1.0))
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, maxR, thinGold);
    canvas.drawCircle(center, maxR * 0.88, goldPaint);
    canvas.drawCircle(center, maxR * 0.62, thinGold);

    const petals = 12;
    for (int i = 0; i < petals; i++) {
      final a = (2 * math.pi / petals) * i;
      final aMid1 = a + (math.pi / petals) * 0.5;
      final tip = Offset(
        center.dx + math.cos(a) * maxR * 0.88,
        center.dy + math.sin(a) * maxR * 0.88,
      );
      final ctrl1 = Offset(
        center.dx + math.cos(aMid1) * maxR * 0.54,
        center.dy + math.sin(aMid1) * maxR * 0.54,
      );
      final ctrl2 = Offset(
        center.dx + math.cos(a - (math.pi / petals) * 0.5) * maxR * 0.54,
        center.dy + math.sin(a - (math.pi / petals) * 0.5) * maxR * 0.54,
      );
      final petal = Path()
        ..moveTo(center.dx, center.dy)
        ..quadraticBezierTo(ctrl1.dx, ctrl1.dy, tip.dx, tip.dy)
        ..quadraticBezierTo(ctrl2.dx, ctrl2.dy, center.dx, center.dy);
      canvas.drawPath(petal, oliveFill);
      canvas.drawPath(petal, thinGold);
    }

    for (int i = 0; i < petals; i++) {
      final a = (2 * math.pi / petals) * i;
      final pos = Offset(
        center.dx + math.cos(a) * maxR * 0.88,
        center.dy + math.sin(a) * maxR * 0.88,
      );
      canvas.drawCircle(
        pos,
        2.3,
        Paint()..color = primaryGold.withValues(alpha: 0.82 * progress.clamp(0.0, 1.0)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant IslamicMandalaPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Subtle expanding golden ambient particles for the splash sequence.
class GoldenParticlesPainter extends CustomPainter {
  final double progress;
  final Color color;

  const GoldenParticlesPainter({
    required this.progress,
    this.color = AppColors.goldLight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxDist = math.min(size.width, size.height) * 0.56;
    const count = 28;
    final fade = (1.0 - (progress - 0.5).abs() * 1.4).clamp(0.0, 1.0);

    for (int i = 0; i < count; i++) {
      final seedAngle = (i * 2.3999632) % (2 * math.pi);
      final speed = 0.45 + ((i * 37) % 100) / 140.0;
      final radius = (1.2 + ((i * 19) % 3) * 0.9) * (0.7 + progress * 0.5);
      final dist = maxDist * progress * speed;
      final dx = center.dx + math.cos(seedAngle) * dist;
      final dy = center.dy + math.sin(seedAngle) * dist;

      final paint = Paint()
        ..color = color.withValues(alpha: (0.18 + (i % 4) * 0.14) * fade);
      canvas.drawCircle(Offset(dx, dy), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant GoldenParticlesPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Exact Sakina emblem matching the user's reference icon:
/// Lustrous gold crescent moon curving left/bottom + pointed Islamic dome arch +
/// bright ivory open Mushaf (Quran) resting on a crossed golden Rehal stand.
class OpenQuranEmblemPainter extends CustomPainter {
  final Color color;

  const OpenQuranEmblemPainter({this.color = AppColors.sandWarmGold});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;
    final u = math.min(w, h);

    final goldShader =
        AppColors.goldGradient.createShader(Rect.fromLTWH(0, 0, w, h));

    // 1. Gold crescent moon opening toward upper-right (evenOdd / difference)
    final outerCircle = Path()
      ..addOval(Rect.fromCircle(
        center: Offset(cx - u * 0.02, cy + u * 0.02),
        radius: u * 0.42,
      ));
    final innerCircle = Path()
      ..addOval(Rect.fromCircle(
        center: Offset(cx + u * 0.085, cy - u * 0.068),
        radius: u * 0.345,
      ));
    final crescent = Path.combine(PathOperation.difference, outerCircle, innerCircle);
    canvas.drawPath(crescent, Paint()..shader = goldShader);

    // 2. Pointed Islamic Mihrab / Dome arch nestled inside crescent
    final ax = cx + u * 0.035;
    final archTop = cy - u * 0.31;
    final archBase = cy + u * 0.20;
    final archHalfW = u * 0.24;

    final arch = Path()
      ..moveTo(ax - archHalfW, archBase)
      ..cubicTo(
        ax - archHalfW,
        cy - u * 0.08,
        ax - archHalfW * 0.45,
        cy - u * 0.22,
        ax,
        archTop,
      )
      ..cubicTo(
        ax + archHalfW * 0.45,
        cy - u * 0.22,
        ax + archHalfW,
        cy - u * 0.08,
        ax + archHalfW,
        archBase,
      )
      ..close();

    canvas.drawPath(
      arch,
      Paint()..color = const Color(0xFF284833).withValues(alpha: 0.92),
    );
    canvas.drawPath(
      arch,
      Paint()
        ..shader = goldShader
        ..style = PaintingStyle.stroke
        ..strokeWidth = u * 0.024
        ..strokeJoin = StrokeJoin.round,
    );

    // Subtle finial star above arch tip
    final finC = Offset(ax, archTop - u * 0.045);
    final finR = u * 0.038;
    final star = Path();
    for (int i = 0; i < 8; i++) {
      final a = i * math.pi / 4 - math.pi / 2;
      final r = i.isEven ? finR : finR * 0.4;
      final p = Offset(finC.dx + math.cos(a) * r, finC.dy + math.sin(a) * r);
      if (i == 0) {
        star.moveTo(p.dx, p.dy);
      } else {
        star.lineTo(p.dx, p.dy);
      }
    }
    star.close();
    canvas.drawPath(star, Paint()..shader = goldShader);

    // 3. Crossed wooden Rehal stand
    final standPaint = Paint()
      ..shader = goldShader
      ..style = PaintingStyle.stroke
      ..strokeWidth = u * 0.034
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(ax - u * 0.16, cy + u * 0.16),
      Offset(ax + u * 0.15, cy + u * 0.31),
      standPaint,
    );
    canvas.drawLine(
      Offset(ax + u * 0.16, cy + u * 0.16),
      Offset(ax - u * 0.15, cy + u * 0.31),
      standPaint,
    );

    // 4. Ivory open Mushaf (Quran)
    final bookCy = cy + u * 0.06;
    final spineTop = Offset(ax, bookCy - u * 0.06);
    final spineBot = Offset(ax, bookCy + u * 0.13);

    final leftPage = Path()
      ..moveTo(spineTop.dx, spineTop.dy)
      ..quadraticBezierTo(ax - u * 0.11, bookCy - u * 0.14, ax - u * 0.21, bookCy - u * 0.10)
      ..lineTo(ax - u * 0.23, bookCy + u * 0.095)
      ..quadraticBezierTo(ax - u * 0.11, bookCy + u * 0.065, spineBot.dx, spineBot.dy)
      ..close();

    final rightPage = Path()
      ..moveTo(spineTop.dx, spineTop.dy)
      ..quadraticBezierTo(ax + u * 0.11, bookCy - u * 0.14, ax + u * 0.21, bookCy - u * 0.10)
      ..lineTo(ax + u * 0.23, bookCy + u * 0.095)
      ..quadraticBezierTo(ax + u * 0.11, bookCy + u * 0.065, spineBot.dx, spineBot.dy)
      ..close();

    canvas.drawPath(leftPage, Paint()..color = AppColors.warmOffWhite);
    canvas.drawPath(rightPage, Paint()..color = AppColors.softSand);

    final pageBorder = Paint()
      ..color = AppColors.sandWarmGold
      ..style = PaintingStyle.stroke
      ..strokeWidth = u * 0.015;
    canvas.drawPath(leftPage, pageBorder);
    canvas.drawPath(rightPage, pageBorder);

    // Delicate page script lines
    final linePaint = Paint()
      ..color = AppColors.sandWarmGold.withValues(alpha: 0.72)
      ..strokeWidth = u * 0.011
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 3; i++) {
      final dy = i * u * 0.036;
      canvas.drawLine(
        Offset(ax - u * 0.17, bookCy - u * 0.03 + dy),
        Offset(ax - u * 0.045, bookCy - u * 0.012 + dy),
        linePaint,
      );
      canvas.drawLine(
        Offset(ax + u * 0.045, bookCy - u * 0.012 + dy),
        Offset(ax + u * 0.17, bookCy - u * 0.03 + dy),
        linePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant OpenQuranEmblemPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Ornate double-line golden Islamic pointed arch frame for the Splash/Welcome screen.
class MihrabArchFramePainter extends CustomPainter {
  final Color color;

  const MihrabArchFramePainter({this.color = AppColors.sandWarmGold});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final outer = _buildArchPath(w, h, insetX: 20, topY: 36);
    final inner = _buildArchPath(w, h, insetX: 30, topY: 48);

    canvas.drawPath(
      outer,
      Paint()
        ..color = color.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.drawPath(
      inner,
      Paint()
        ..color = color.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );
  }

  Path _buildArchPath(double w, double h, {required double insetX, required double topY}) {
    final cx = w / 2;
    final shoulderY = topY + h * 0.22;
    return Path()
      ..moveTo(insetX, h + 10)
      ..lineTo(insetX, shoulderY)
      ..cubicTo(insetX, topY + h * 0.10, cx - (cx - insetX) * 0.38, topY + h * 0.04, cx, topY)
      ..cubicTo(cx + (cx - insetX) * 0.38, topY + h * 0.04, w - insetX, topY + h * 0.10, w - insetX, shoulderY)
      ..lineTo(w - insetX, h + 10);
  }

  @override
  bool shouldRepaint(covariant MihrabArchFramePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Subtle mosque dome & crescent silhouette watermark for the curved Home header.
class MosqueSilhouettePainter extends CustomPainter {
  final Color color;

  const MosqueSilhouettePainter({this.color = const Color(0x16E6C868)});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final fill = Paint()..color = color;

    // Central dome
    final dome = Path()
      ..moveTo(w * 0.36, h)
      ..lineTo(w * 0.36, h * 0.64)
      ..quadraticBezierTo(w * 0.36, h * 0.32, w * 0.50, h * 0.20)
      ..quadraticBezierTo(w * 0.64, h * 0.32, w * 0.64, h * 0.64)
      ..lineTo(w * 0.64, h)
      ..close();
    canvas.drawPath(dome, fill);

    // Side smaller domes
    for (final cx in [0.22, 0.78]) {
      final sd = Path()
        ..moveTo(w * (cx - 0.09), h)
        ..lineTo(w * (cx - 0.09), h * 0.76)
        ..quadraticBezierTo(w * cx, h * 0.44, w * (cx + 0.09), h * 0.76)
        ..lineTo(w * (cx + 0.09), h)
        ..close();
      canvas.drawPath(sd, fill);
    }

    // Two slender minarets
    for (final mx in [0.10, 0.90]) {
      canvas.drawRect(
        Rect.fromLTWH(w * mx - 5, h * 0.28, 10, h * 0.72),
        fill,
      );
      final cap = Path()
        ..moveTo(w * mx - 7, h * 0.28)
        ..lineTo(w * mx, h * 0.14)
        ..lineTo(w * mx + 7, h * 0.28)
        ..close();
      canvas.drawPath(cap, fill);
    }
  }

  @override
  bool shouldRepaint(covariant MosqueSilhouettePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Ornamental double-line gold frame with decorative corner brackets for "آية اليوم".
class OrnamentalAyahFramePainter extends CustomPainter {
  final Color color;

  const OrnamentalAyahFramePainter({this.color = AppColors.sandWarmGold});

  @override
  void paint(Canvas canvas, Size size) {
    final outerRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(4, 4, size.width - 8, size.height - 8),
      const Radius.circular(18),
    );
    final innerRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(10, 10, size.width - 20, size.height - 20),
      const Radius.circular(14),
    );

    canvas.drawRRect(
      outerRect,
      Paint()
        ..color = color.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.drawRRect(
      innerRect,
      Paint()
        ..color = color.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85,
    );

    // Subtle ornamental diamond accents at the four corners
    final dotPaint = Paint()..color = color.withValues(alpha: 0.85);
    const pad = 10.0;
    final corners = [
      const Offset(pad, pad),
      Offset(size.width - pad, pad),
      Offset(pad, size.height - pad),
      Offset(size.width - pad, size.height - pad),
    ];
    for (final c in corners) {
      final d = Path()
        ..moveTo(c.dx, c.dy - 4)
        ..lineTo(c.dx + 4, c.dy)
        ..lineTo(c.dx, c.dy + 4)
        ..lineTo(c.dx - 4, c.dy)
        ..close();
      canvas.drawPath(d, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant OrnamentalAyahFramePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Golden 8-point Islamic star medallion painter for Surah & Juz numbers.
class IslamicStarBadgePainter extends CustomPainter {
  final Color strokeColor;
  final Color fillColor;

  const IslamicStarBadgePainter({
    this.strokeColor = AppColors.sandWarmGold,
    this.fillColor = const Color(0x22C5A059),
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final rOuter = math.min(size.width, size.height) * 0.48;
    final rInner = rOuter * 0.72;
    final path = Path();
    for (int i = 0; i < 16; i++) {
      final a = (math.pi / 8) * i - math.pi / 2;
      final r = i.isEven ? rOuter : rInner;
      final p = Offset(center.dx + math.cos(a) * r, center.dy + math.sin(a) * r);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = fillColor);
    canvas.drawPath(
      path,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant IslamicStarBadgePainter oldDelegate) =>
      oldDelegate.strokeColor != strokeColor || oldDelegate.fillColor != fillColor;
}

/// Authentic Madinah paper Mushaf page frame with double golden border,
/// ornamental corner rosettes, and subtle alternating book-spine gutter shadow.
class MushafPageFramePainter extends CustomPainter {
  final int pageNumber;
  final bool nightMode;

  const MushafPageFramePainter({
    required this.pageNumber,
    this.nightMode = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final borderColor = nightMode
        ? const Color(0x88C5A059)
        : const Color(0xFFC5A059);
    final innerColor = nightMode
        ? const Color(0x556B8E78)
        : const Color(0x88466A53);

    // Subtle book-spine inner shadow alternating left/right like a bound Mushaf
    final spineOnLeft = pageNumber.isOdd;
    final spineRect = spineOnLeft
        ? Rect.fromLTWH(0, 0, 26, h)
        : Rect.fromLTWH(w - 26, 0, 26, h);
    final spineColors = nightMode
        ? [Colors.black.withValues(alpha: 0.36), Colors.transparent]
        : [const Color(0xFF7B633A).withValues(alpha: 0.16), Colors.transparent];
    canvas.drawRect(
      spineRect,
      Paint()
        ..shader = LinearGradient(
          begin: spineOnLeft ? Alignment.centerLeft : Alignment.centerRight,
          end: spineOnLeft ? Alignment.centerRight : Alignment.centerLeft,
          colors: spineColors,
        ).createShader(spineRect),
    );

    // Outer double border
    const outerPad = 8.0;
    const innerPad = 13.0;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(outerPad, outerPad, w - outerPad * 2, h - outerPad * 2),
        const Radius.circular(10),
      ),
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(innerPad, innerPad, w - innerPad * 2, h - innerPad * 2),
        const Radius.circular(7),
      ),
      Paint()
        ..color = innerColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85,
    );

    // Four delicate corner diamond rosettes
    final rosettePaint = Paint()..color = borderColor;
    final corners = [
      const Offset(innerPad, innerPad),
      Offset(w - innerPad, innerPad),
      Offset(innerPad, h - innerPad),
      Offset(w - innerPad, h - innerPad),
    ];
    for (final c in corners) {
      final path = Path()
        ..moveTo(c.dx, c.dy - 4.2)
        ..lineTo(c.dx + 4.2, c.dy)
        ..lineTo(c.dx, c.dy + 4.2)
        ..lineTo(c.dx - 4.2, c.dy)
        ..close();
      canvas.drawPath(path, rosettePaint);
    }
  }

  @override
  bool shouldRepaint(covariant MushafPageFramePainter oldDelegate) =>
      oldDelegate.pageNumber != pageNumber || oldDelegate.nightMode != nightMode;
}

/// Compact bilingual toggle pill (Arabic primary ↔ English) for top bars & menus.
class LanguageTogglePill extends StatelessWidget {
  final bool isArabic;
  final VoidCallback onToggle;
  final bool darkSurface;

  const LanguageTogglePill({
    super.key,
    required this.isArabic,
    required this.onToggle,
    this.darkSurface = false,
  });

  @override
  Widget build(BuildContext context) {
    final useDark =
        darkSurface || Theme.of(context).brightness == Brightness.dark;
    final bg = useDark
        ? Colors.white.withValues(alpha: 0.12)
        : AppColors.softCardTint;
    final border = useDark
        ? AppColors.goldLight.withValues(alpha: 0.42)
        : AppColors.goldHairline;
    final fg = useDark ? AppColors.warmOffWhite : AppColors.deepForestOlive;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          HapticFeedback.selectionClick();
          onToggle();
        },
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: border, width: 0.9),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.language_rounded,
                size: 14,
                color: useDark ? AppColors.goldLight : AppColors.sandWarmGold,
              ),
              const SizedBox(width: 4),
              Text(
                isArabic ? 'EN' : 'عربي',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact 1-tap dark/light mode toggle button matching [LanguageTogglePill].
class DarkModeToggleButton extends StatelessWidget {
  final bool isDark;
  final VoidCallback onToggle;
  final bool darkSurface;
  final String? tooltip;

  const DarkModeToggleButton({
    super.key,
    required this.isDark,
    required this.onToggle,
    this.darkSurface = false,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final useDark =
        darkSurface || isDark || Theme.of(context).brightness == Brightness.dark;
    final bg = useDark
        ? Colors.white.withValues(alpha: 0.12)
        : AppColors.softCardTint;
    final border = useDark
        ? AppColors.goldLight.withValues(alpha: 0.42)
        : AppColors.goldHairline;
    final iconColor =
        isDark ? AppColors.goldLight : (useDark ? AppColors.warmOffWhite : AppColors.deepForestOlive);

    final btn = Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          HapticFeedback.selectionClick();
          onToggle();
        },
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: bg,
            shape: BoxShape.circle,
            border: Border.all(color: border, width: 0.9),
          ),
          child: Icon(
            isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            size: 16,
            color: iconColor,
          ),
        ),
      ),
    );

    if (tooltip == null) return btn;
    return Tooltip(message: tooltip!, child: btn);
  }
}

/// Reusable luxury card with warm tinted surface (or deep emerald in dark mode)
/// and thin champagne-gold border.
class SakinaCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color? color;
  final Gradient? gradient;
  final double borderRadius;
  final VoidCallback? onTap;
  final bool showArabesque;

  const SakinaCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.color,
    this.gradient,
    this.borderRadius = 22,
    this.onTap,
    this.showArabesque = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final defaultColor = isDark ? AppColors.nightCard : AppColors.softCardElevated;

    Widget content = Padding(padding: padding, child: child);
    if (showArabesque) {
      content = Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(borderRadius),
              child: const CustomPaint(
                painter: ArabesquePatternPainter(color: Color(0x14D4AF37)),
              ),
            ),
          ),
          content,
        ],
      );
    }

    final box = Container(
      margin: margin,
      decoration: BoxDecoration(
        color: gradient == null ? (color ?? defaultColor) : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: gradient != null
              ? AppColors.sandWarmGold.withValues(alpha: 0.40)
              : AppColors.goldHairline,
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: gradient != null ? 0.34 : 0.24)
                : AppColors.deepForestOlive
                    .withValues(alpha: gradient != null ? 0.16 : 0.05),
            blurRadius: gradient != null ? 22 : 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: content,
    );

    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(borderRadius),
        onTap: onTap,
        child: box,
      ),
    );
  }
}
