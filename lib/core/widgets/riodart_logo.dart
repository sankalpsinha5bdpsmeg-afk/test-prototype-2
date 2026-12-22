import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';

/// Displays your uploaded light/dark Riodart logo PNGs with safe fallback
class RiodartLogo extends StatelessWidget {
  final double size;
  final bool? forceDark;

  const RiodartLogo({
    super.key,
    this.size = 28,
    this.forceDark,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = forceDark ?? Theme.of(context).brightness == Brightness.dark;
    final assetPath =
        isDark ? 'assets/images/logo_dark.png' : 'assets/images/logo_light.png';

    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.24),
      child: Image.asset(
        assetPath,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _FallbackLogoPainter(isDark: isDark),
          ),
        ),
      ),
    );
  }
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
          child: RiodartLogo(size: fontSize * 1.05),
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

class SwordBadge extends StatelessWidget {
  final Color color;
  final double size;

  const SwordBadge({
    super.key,
    required this.color,
    this.size = 34,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withAlpha(32),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withAlpha(110), width: 1.2),
      ),
      child: Center(
        child: Transform.rotate(
          angle: 0.75,
          child: Icon(
            Icons.bolt_rounded,
            color: color,
            size: size * 0.62,
          ),
        ),
      ),
    );
  }
}

class _FallbackLogoPainter extends CustomPainter {
  final bool isDark;

  _FallbackLogoPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.48, size.height * 0.52);
    final outerRadius = size.width * 0.42;
    final innerRadius = size.width * 0.25;

    final outerPaint = Paint()
      ..color = isDark ? const Color(0xFFF3F6F9) : AppColors.lightNavy
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.115
      ..strokeCap = StrokeCap.round;

    final innerPaint = Paint()
      ..color = isDark ? AppColors.darkMint : AppColors.lightTeal
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.105
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: outerRadius),
      -0.18,
      math.pi * 1.66,
      false,
      outerPaint,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: innerRadius),
      -0.05,
      math.pi * 1.56,
      false,
      innerPaint,
    );

    final dotPaint = Paint()..color = AppColors.coral;
    canvas.drawCircle(center, size.width * 0.125, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _FallbackLogoPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}
