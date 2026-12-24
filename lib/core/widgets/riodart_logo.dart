import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/models/study_models.dart';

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
      child: CustomPaint(painter: RiodartLogoPainter(isDark: isDark)),
    );
    if (!showRoundedBox) return logo;
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(size * 0.24),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: CustomPaint(painter: RiodartLogoPainter(isDark: isDark)),
    );
  }
}

class RiodartLogoPainter extends CustomPainter {
  final bool isDark;
  final double ringProgress;
  final double dartProgress;
  final double guideOpacity;

  const RiodartLogoPainter({
    required this.isDark,
    this.ringProgress = 1.0,
    this.dartProgress = 1.0,
    this.guideOpacity = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.46, size.height * 0.54);
    final outerR = size.width * 0.37;
    final innerR = size.width * 0.22;

    final outerColor = isDark ? AppColors.darkTextPrimary : AppColors.lightNavy;
    final innerColor = isDark ? AppColors.darkMint : AppColors.lightTeal;
    const dartColor = AppColors.coral;

    if (guideOpacity > 0.01) {
      final gp = Paint()
        ..color = dartColor.withAlpha((guideOpacity * 70).round())
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(size.width * 0.96, size.height * 0.04),
        center,
        gp,
      );
    }

    if (ringProgress > 0.01) {
      final pOuter = Paint()
        ..color = outerColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.095
        ..strokeCap = StrokeCap.round;
      final pInner = Paint()
        ..color = innerColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.088
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: outerR),
        -0.14,
        math.pi * 1.66 * ringProgress,
        false,
        pOuter,
      );
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: innerR),
        -0.02,
        math.pi * 1.56 * ringProgress,
        false,
        pInner,
      );
    }

    final bullScale = (0.35 + 0.65 * dartProgress).clamp(0.0, 1.0);
    canvas.drawCircle(
      center,
      size.width * 0.105 * bullScale,
      Paint()..color = dartColor,
    );

    if (dartProgress > 0.01) {
      final travel = (1.0 - dartProgress) * size.width * 0.62;
      final tip = Offset(center.dx + travel, center.dy - travel);
      final tail = Offset(size.width * 0.74 + travel, size.height * 0.26 - travel);

      canvas.drawLine(
        tip,
        tail,
        Paint()
          ..color = dartColor
          ..strokeWidth = size.width * 0.072
          ..strokeCap = StrokeCap.round,
      );

      final fletch = Path()
        ..moveTo(size.width * 0.64 + travel, size.height * 0.21 - travel)
        ..lineTo(size.width * 0.80 + travel, size.height * 0.07 - travel)
        ..lineTo(size.width * 0.80 + travel, size.height * 0.19 - travel)
        ..lineTo(size.width * 0.92 + travel, size.height * 0.20 - travel)
        ..lineTo(size.width * 0.79 + travel, size.height * 0.35 - travel)
        ..lineTo(size.width * 0.69 + travel, size.height * 0.29 - travel)
        ..close();
      canvas.drawPath(fletch, Paint()..color = dartColor);
    }
  }

  @override
  bool shouldRepaint(covariant RiodartLogoPainter old) =>
      old.isDark != isDark ||
      old.ringProgress != ringProgress ||
      old.dartProgress != dartProgress ||
      old.guideOpacity != guideOpacity;
}

class RiodartWordmark extends StatelessWidget {
  final double fontSize;

  const RiodartWordmark({super.key, this.fontSize = 21});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppColors.darkTextPrimary : AppColors.lightNavy;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          'Ri',
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: textColor,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: RiodartLogo(size: fontSize * 1.0),
        ),
        Text(
          'Dart',
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: textColor,
          ),
        ),
      ],
    );
  }
}

/// Loads user's uploaded sword PNG when present; otherwise draws a bespoke
/// 100% original procedural geometric blade unique to each rank tier.
class SwordBadge extends StatelessWidget {
  final SwordRank rank;
  final double size;

  const SwordBadge({
    super.key,
    required this.rank,
    this.size = 42,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.22),
        child: Image.asset(
          rank.assetPath,
          width: size,
          height: size,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => CustomPaint(
            painter: _OriginalBladePainter(rank: rank),
          ),
        ),
      ),
    );
  }
}

class _OriginalBladePainter extends CustomPainter {
  final SwordRank rank;

  _OriginalBladePainter({required this.rank});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;

    // Subtle matte backdrop shield
    final bgRect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(w * 0.22),
    );
    canvas.drawRRect(
      bgRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            rank.color.withAlpha(38),
            const Color(0xFF0C151B),
          ],
        ).createShader(Offset.zero & size),
    );
    canvas.drawRRect(
      bgRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = rank.color.withAlpha(110),
    );

    // Tier-scaled blade width & ornament geometry
    final bladeHalfW = w * (0.08 + (rank.level >= 7 ? 0.02 : 0.0));
    final tipY = h * 0.12;
    final baseY = h * 0.66;

    // Left blade facet
    final leftFacet = Path()
      ..moveTo(cx, tipY)
      ..lineTo(cx - bladeHalfW, tipY + h * 0.12)
      ..lineTo(cx - bladeHalfW * 0.85, baseY)
      ..lineTo(cx, baseY)
      ..close();
    canvas.drawPath(
      leftFacet,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [rank.accentColor, rank.color],
        ).createShader(Rect.fromLTWH(0, tipY, w, baseY - tipY)),
    );

    // Right blade facet (darker contrast ridge)
    final rightFacet = Path()
      ..moveTo(cx, tipY)
      ..lineTo(cx + bladeHalfW, tipY + h * 0.12)
      ..lineTo(cx + bladeHalfW * 0.85, baseY)
      ..lineTo(cx, baseY)
      ..close();
    canvas.drawPath(rightFacet, Paint()..color = rank.color.withAlpha(220));

    // Guard geometry varies by tier for distinct silhouettes
    final guardPaint = Paint()..color = rank.level >= 4 ? rank.accentColor : const Color(0xFF8C7B65);
    final guardY = baseY + h * 0.02;
    final wingSpan = w * (0.20 + math.min(rank.level, 10) * 0.015);
    final guardPath = Path();
    if (rank.level >= 6) {
      guardPath
        ..moveTo(cx - wingSpan, guardY - h * 0.06)
        ..lineTo(cx, guardY + h * 0.03)
        ..lineTo(cx + wingSpan, guardY - h * 0.06)
        ..lineTo(cx + wingSpan * 0.65, guardY + h * 0.05)
        ..lineTo(cx, guardY + h * 0.07)
        ..lineTo(cx - wingSpan * 0.65, guardY + h * 0.05)
        ..close();
    } else {
      guardPath
        ..addRRect(RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, guardY), width: wingSpan * 2, height: h * 0.07),
          Radius.circular(w * 0.04),
        ));
    }
    canvas.drawPath(guardPath, guardPaint);

    // Grip & pommel gem
    canvas.drawRect(
      Rect.fromCenter(center: Offset(cx, h * 0.77), width: w * 0.08, height: h * 0.16),
      Paint()..color = const Color(0xFF3E2F26),
    );
    canvas.drawCircle(
      Offset(cx, h * 0.87),
      w * 0.05,
      Paint()..color = rank.accentColor,
    );

    if (rank.level >= 3) {
      canvas.drawCircle(
        Offset(cx, guardY + h * 0.01),
        w * 0.038,
        Paint()..color = rank.accentColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _OriginalBladePainter old) =>
      old.rank.level != rank.level;
}
