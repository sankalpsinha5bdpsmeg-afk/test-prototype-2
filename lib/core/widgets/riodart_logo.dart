import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';

/// Clean rounded-corner vector RioDart logo (dart stays neatly inside bounds)
class RiodartLogo extends StatelessWidget {
  final double size;
  final bool? forceDark;
  final bool showRoundedBox;

  const RiodartLogo({
    super.key,
    this.size = 28,
    this.forceDark,
    this.showRoundedBox = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = forceDark ?? Theme.of(context).brightness == Brightness.dark;
    final logo = SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: RiodartLogoPainter(isDark: isDark),
      ),
    );

    if (!showRoundedBox) return logo;

    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF132633) : const Color(0xFFF3F5F4),
        borderRadius: BorderRadius.circular(size * 0.24),
        border: Border.all(
          color: (isDark ? Colors.white : Colors.black).withAlpha(22),
        ),
      ),
      child: CustomPaint(
        painter: RiodartLogoPainter(isDark: isDark),
      ),
    );
  }
}

class RiodartLogoPainter extends CustomPainter {
  final bool isDark;
  final double dartProgress; // 0.0 -> off-pad, 1.0 -> landed in bullseye
  final double ringProgress; // 0.0 -> hidden, 1.0 -> full rings

  const RiodartLogoPainter({
    required this.isDark,
    this.dartProgress = 1.0,
    this.ringProgress = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.46, size.height * 0.54);
    final outerRadius = size.width * 0.38;
    final innerRadius = size.width * 0.23;

    final outerColor = isDark ? const Color(0xFFF3F6F9) : AppColors.lightNavy;
    final innerColor = isDark ? AppColors.darkMint : AppColors.lightTeal;
    const dartColor = AppColors.coral;

    final outerPaint = Paint()
      ..color = outerColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.105
      ..strokeCap = StrokeCap.round;

    final innerPaint = Paint()
      ..color = innerColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.095
      ..strokeCap = StrokeCap.round;

    if (ringProgress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: outerRadius),
        -0.14,
        math.pi * 1.64 * ringProgress,
        false,
        outerPaint,
      );

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: innerRadius),
        -0.02,
        math.pi * 1.54 * ringProgress,
        false,
        innerPaint,
      );
    }

    // Center bullseye dot
    final dotScale = (0.35 + 0.65 * dartProgress).clamp(0.0, 1.0);
    final dotPaint = Paint()..color = dartColor;
    canvas.drawCircle(center, size.width * 0.11 * dotScale, dotPaint);

    // Dart shaft + fletching flying cleanly into center (never outside box at 1.0)
    if (dartProgress > 0.01) {
      final travel = (1.0 - dartProgress) * size.width * 0.72;
      final tip = Offset(center.dx + travel, center.dy - travel);
      final tailBase = Offset(
        size.width * 0.74 + travel,
        size.height * 0.26 - travel,
      );

      final shaftPaint = Paint()
        ..color = dartColor
        ..strokeWidth = size.width * 0.08
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(tip, tailBase, shaftPaint);

      final fletchPath = Path()
        ..moveTo(size.width * 0.64 + travel, size.height * 0.21 - travel)
        ..lineTo(size.width * 0.80 + travel, size.height * 0.07 - travel)
        ..lineTo(size.width * 0.81 + travel, size.height * 0.19 - travel)
        ..lineTo(size.width * 0.93 + travel, size.height * 0.20 - travel)
        ..lineTo(size.width * 0.79 + travel, size.height * 0.36 - travel)
        ..lineTo(size.width * 0.69 + travel, size.height * 0.30 - travel)
        ..close();
      canvas.drawPath(fletchPath, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant RiodartLogoPainter oldDelegate) =>
      oldDelegate.isDark != isDark ||
      oldDelegate.dartProgress != dartProgress ||
      oldDelegate.ringProgress != ringProgress;
}

class RiodartWordmark extends StatelessWidget {
  final double fontSize;

  const RiodartWordmark({super.key, this.fontSize = 22});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppColors.darkMint : AppColors.lightNavy;

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          'Ri',
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            color: textColor,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: RiodartLogo(size: fontSize * 1.02),
        ),
        Text(
          'Dart',
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            color: textColor,
          ),
        ),
      ],
    );
  }
}

/// Pixel-inspired sword graphic matching the CEO's dashboard banner design
class SwordBadge extends StatelessWidget {
  final Color color;
  final double size;

  const SwordBadge({
    super.key,
    required this.color,
    this.size = 36,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _PixelSwordPainter(color: color),
      ),
    );
  }
}

class _PixelSwordPainter extends CustomPainter {
  final Color color;

  _PixelSwordPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 10;
    final bladePaint = Paint()..color = color;
    final highlightPaint = Paint()..color = Colors.white.withAlpha(185);
    final hiltPaint = Paint()..color = const Color(0xFF7B61FF);
    final handlePaint = Paint()..color = const Color(0xFF9E7752);

    void px(int x, int y, Paint p) {
      canvas.drawRect(Rect.fromLTWH(x * u, y * u, u * 1.05, u * 1.05), p);
    }

    // Diagonal blade from top-right to lower-left
    px(8, 1, bladePaint);
    px(7, 1, highlightPaint);
    px(8, 2, bladePaint);
    px(7, 2, bladePaint);
    px(6, 2, highlightPaint);
    px(7, 3, bladePaint);
    px(6, 3, bladePaint);
    px(5, 3, highlightPaint);
    px(6, 4, bladePaint);
    px(5, 4, bladePaint);
    px(4, 4, highlightPaint);
    px(5, 5, bladePaint);
    px(4, 5, bladePaint);
    px(3, 5, highlightPaint);

    // Crossguard
    px(2, 4, hiltPaint);
    px(3, 6, hiltPaint);
    px(4, 7, hiltPaint);
    px(5, 7, hiltPaint);
    px(2, 5, hiltPaint);

    // Handle + pommel
    px(2, 7, handlePaint);
    px(1, 8, hiltPaint);
  }

  @override
  bool shouldRepaint(covariant _PixelSwordPainter oldDelegate) =>
      oldDelegate.color != color;
}
