import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:riodart/services/sword_engine.dart';

/// Auto-loads uploaded PNGs (`assets/images/sword_0X_*.png`) if present;
/// otherwise renders 10 distinct metallic blade silhouettes with connected hilts.
class SwordEmblem extends StatefulWidget {
  final SwordRank rank;
  final double size;
  final bool animate;

  const SwordEmblem({
    super.key,
    required this.rank,
    this.size = 64,
    this.animate = true,
  });

  @override
  State<SwordEmblem> createState() => _SwordEmblemState();
}

class _SwordEmblemState extends State<SwordEmblem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmer;

  @override
  void initState() {
    super.initState();
    _shimmer = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    );
    if (widget.animate) _shimmer.repeat();
  }

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      widget.rank.assetPath,
      width: widget.size,
      height: widget.size,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => AnimatedBuilder(
        animation: _shimmer,
        builder: (_, __) => CustomPaint(
          size: Size.square(widget.size),
          painter: _SwordPainter(rank: widget.rank, shimmer: _shimmer.value),
        ),
      ),
    );
  }
}

class _SwordPainter extends CustomPainter {
  final SwordRank rank;
  final double shimmer;

  const _SwordPainter({required this.rank, required this.shimmer});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final lv = rank.level;
    canvas.save();
    canvas.translate(s * 0.5, s * 0.52);
    canvas.rotate(-math.pi / 4);

    final bTop = -s * (0.37 + (lv * 0.004));
    final bBase = s * 0.11;
    final halfW = s * (lv == 6 || lv == 7 ? 0.072 : (lv == 8 ? 0.036 : 0.052));

    final blade = Path();
    if (lv == 8 || lv == 5) {
      // Curved Katana / Sabre silhouette
      blade
        ..moveTo(halfW * 0.5, bTop)
        ..quadraticBezierTo(halfW * 1.4, -s * 0.10, halfW * 0.7, bBase)
        ..lineTo(-halfW * 0.7, bBase)
        ..quadraticBezierTo(-halfW * 0.2, -s * 0.10, halfW * 0.5, bTop)
        ..close();
    } else if (lv == 6 || lv == 7) {
      // Heavy Greatsword / Claymore silhouette
      blade
        ..moveTo(0, bTop)
        ..lineTo(halfW, bTop + s * 0.10)
        ..lineTo(halfW * 0.92, bBase)
        ..lineTo(-halfW * 0.92, bBase)
        ..lineTo(-halfW, bTop + s * 0.10)
        ..close();
    } else if (lv == 10 || lv == 9) {
      // Flared Celestial Excalibur / Solar Blade
      blade
        ..moveTo(0, bTop)
        ..lineTo(halfW * 1.15, bTop + s * 0.12)
        ..lineTo(halfW * 0.72, -s * 0.04)
        ..lineTo(halfW * 1.02, bBase)
        ..lineTo(-halfW * 1.02, bBase)
        ..lineTo(-halfW * 0.72, -s * 0.04)
        ..lineTo(-halfW * 1.15, bTop + s * 0.12)
        ..close();
    } else {
      // Clean Tapered Broadsword / Gladius / Rapier
      blade
        ..moveTo(0, bTop)
        ..lineTo(halfW, bTop + s * 0.12)
        ..lineTo(halfW * 0.80, bBase)
        ..lineTo(-halfW * 0.80, bBase)
        ..lineTo(-halfW, bTop + s * 0.12)
        ..close();
    }

    final shader = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [rank.bladeTop, rank.bladeBottom, rank.bladeTop],
    ).createShader(Rect.fromLTRB(-halfW * 1.5, bTop, halfW * 1.5, bBase));
    canvas.drawPath(blade, Paint()..shader = shader);

    // Subtle specular sweep
    canvas.save();
    canvas.clipPath(blade);
    final sweepY = bTop + (bBase - bTop) * shimmer;
    canvas.drawRect(
      Rect.fromLTRB(-halfW * 2, sweepY - s * 0.035, halfW * 2, sweepY + s * 0.035),
      Paint()..color = Colors.white.withAlpha(95),
    );
    canvas.restore();

    // Central ridge
    canvas.drawLine(
      Offset(0, bTop + s * 0.12),
      Offset(0, bBase - s * 0.02),
      Paint()
        ..color = Colors.white.withAlpha(115)
        ..strokeWidth = s * 0.012,
    );

    // Crossguard (winged for high tiers)
    final guardHalfW = s * (lv >= 7 ? 0.19 : (lv == 8 ? 0.10 : 0.15));
    final guard = Path();
    if (lv >= 9) {
      guard
        ..moveTo(-guardHalfW, bBase - s * 0.035)
        ..lineTo(-guardHalfW * 0.3, bBase + s * 0.01)
        ..lineTo(guardHalfW * 0.3, bBase + s * 0.01)
        ..lineTo(guardHalfW, bBase - s * 0.035)
        ..lineTo(guardHalfW * 0.85, bBase + s * 0.05)
        ..lineTo(-guardHalfW * 0.85, bBase + s * 0.05)
        ..close();
      canvas.drawPath(guard, Paint()..color = rank.accent);
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(0, bBase + s * 0.018),
            width: guardHalfW * 2,
            height: s * 0.048,
          ),
          Radius.circular(s * 0.018),
        ),
        Paint()..color = rank.accent,
      );
    }

    // Connected Grip + Pommel (zero gap!)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(-s * 0.027, bBase + s * 0.03, s * 0.027, bBase + s * 0.215),
        Radius.circular(s * 0.014),
      ),
      Paint()..color = const Color(0xFF283037),
    );
    canvas.drawCircle(
      Offset(0, bBase + s * 0.22),
      s * 0.042,
      Paint()..color = rank.accent,
    );
    canvas.drawCircle(
      Offset(0, bBase + s * 0.22),
      s * 0.018,
      Paint()..color = Colors.white.withAlpha(200),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SwordPainter old) =>
      old.rank.level != rank.level || old.shimmer != shimmer;
}
