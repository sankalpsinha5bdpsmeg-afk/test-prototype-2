import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:riodart/services/sword_engine.dart';

class SwordEmblem extends StatefulWidget {
  final SwordRank rank;
  final double size;
  final bool animate;

  const SwordEmblem({
    super.key,
    required this.rank,
    this.size = 74,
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
      duration: const Duration(milliseconds: 2800),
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
    final cx = s * 0.5;
    final cy = s * 0.5;

    // Tier halo aura
    final aura = RadialGradient(
      colors: [
        rank.accent.withAlpha(55 + (rank.level * 5).clamp(0, 60)),
        rank.accent.withAlpha(0),
      ],
    ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: s * 0.48));
    canvas.drawCircle(Offset(cx, cy), s * 0.48, Paint()..shader = aura);

    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(-math.pi / 4);

    // Blade geometry scales subtly with rank prestige
    final bHalfW = s * (0.048 + rank.level * 0.0022);
    final bTop = -s * (0.37 + rank.level * 0.005);
    final bBase = s * 0.12;

    final blade = Path()
      ..moveTo(0, bTop)
      ..lineTo(bHalfW, bTop + s * 0.12)
      ..lineTo(bHalfW * 0.85, bBase)
      ..lineTo(-bHalfW * 0.85, bBase)
      ..lineTo(-bHalfW, bTop + s * 0.12)
      ..close();

    final bladeShader = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [rank.bladeTop, rank.bladeBottom, rank.bladeTop],
    ).createShader(Rect.fromLTRB(-bHalfW, bTop, bHalfW, bBase));
    canvas.drawPath(blade, Paint()..shader = bladeShader);

    // Specular shimmer sweep
    final sweepY = bTop + (bBase - bTop) * shimmer;
    canvas.save();
    canvas.clipPath(blade);
    canvas.drawRect(
      Rect.fromLTRB(
        -bHalfW * 1.4,
        sweepY - s * 0.04,
        bHalfW * 1.4,
        sweepY + s * 0.04,
      ),
      Paint()..color = Colors.white.withAlpha(110),
    );
    canvas.restore();

    // Central fuller
    canvas.drawLine(
      Offset(0, bTop + s * 0.13),
      Offset(0, bBase - s * 0.03),
      Paint()
        ..color = Colors.white.withAlpha(120)
        ..strokeWidth = s * 0.012,
    );

    // Crossguard
    final guardW = s * (0.14 + rank.level * 0.006);
    final guard = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(0, bBase + s * 0.015),
        width: guardW * 2,
        height: s * 0.048,
      ),
      Radius.circular(s * 0.02),
    );
    canvas.drawRRect(
      guard,
      Paint()
        ..shader = LinearGradient(
          colors: [rank.accent, rank.bladeBottom],
        ).createShader(guard.outerRect),
    );

    // Hilt grip
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(0, bBase + s * 0.13),
          width: s * 0.056,
          height: s * 0.18,
        ),
        Radius.circular(s * 0.018),
      ),
      Paint()..color = const Color(0xFF282D32),
    );

    // Pommel gem
    canvas.drawCircle(
      Offset(0, bBase + s * 0.24),
      s * 0.042,
      Paint()..color = rank.accent,
    );
    canvas.drawCircle(
      Offset(0, bBase + s * 0.24),
      s * 0.02,
      Paint()..color = Colors.white.withAlpha(200),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SwordPainter old) =>
      old.rank.level != rank.level || old.shimmer != shimmer;
}
