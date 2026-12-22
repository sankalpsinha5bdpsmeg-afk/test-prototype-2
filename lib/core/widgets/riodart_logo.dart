import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';

/// Custom vector target + dart logo adapting automatically to Light and Dark mode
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
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RiodartLogoPainter(isDark: isDark),
      ),
    );
  }
}

class _RiodartLogoPainter extends CustomPainter {
  final bool isDark;

  _RiodartLogoPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.48, size.height * 0.52);
    final outerRadius = size.width * 0.42;
    final innerRadius = size.width * 0.25;

    final outerColor = isDark ? const Color(0xFFF3F6F9) : AppColors.lightNavy;
    final innerColor = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final dartColor = AppColors.coral;

    final outerPaint = Paint()
      ..color = outerColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.115
      ..strokeCap = StrokeCap.round;

    final innerPaint = Paint()
      ..color = innerColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.105
      ..strokeCap = StrokeCap.round;

    // Open rings leaving space in top-right quadrant for the dart arrow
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

    // Center bullseye dot
    final dotPaint = Paint()..color = dartColor;
    canvas.drawCircle(center, size.width * 0.125, dotPaint);

    // Dart shaft coming from top-right
    final shaftEnd = Offset(size.width * 0.80, size.height * 0.20);
    final shaftPaint = Paint()
      ..color = dartColor
      ..strokeWidth = size.width * 0.085
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(center, shaftEnd, shaftPaint);

    // Dart fletching / tail feather
    final tailPath = Path()
      ..moveTo(size.width * 0.67, size.height * 0.17)
      ..lineTo(size.width * 0.87, size.height * 0.03)
      ..lineTo(size.width * 0.87, size.height * 0.16)
      ..lineTo(size.width * 0.98, size.height * 0.17)
      ..lineTo(size.width * 0.83, size.height * 0.34)
      ..lineTo(size.width * 0.72, size.height * 0.28)
      ..close();
    canvas.drawPath(tailPath, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _RiodartLogoPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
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
          padding: const EdgeInsets.symmetric(horizontal: 1.5),
          child: RiodartLogo(size: fontSize * 0.96),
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
