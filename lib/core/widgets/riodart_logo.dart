import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';

class RiodartMarkPainter extends CustomPainter {
  final bool darkBackground;
  final double ringProgress;
  final double dartProgress;
  final double rippleProgress;

  const RiodartMarkPainter({
    required this.darkBackground,
    this.ringProgress = 1.0,
    this.dartProgress = 1.0,
    this.rippleProgress = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final cx = s * 0.47;
    final cy = s * 0.53;
    final center = Offset(cx, cy);

    final outerColor =
        darkBackground ? AppColors.darkOuterRing : AppColors.lightOuterRing;
    final innerColor =
        darkBackground ? AppColors.darkMint : AppColors.lightTeal;
    final dartColor =
        darkBackground ? AppColors.darkDart : AppColors.lightDart;

    // Stage 1: Ring Formation from single seed point
    if (ringProgress > 0) {
      final rp = ringProgress.clamp(0.0, 1.0);
      if (rp < 0.14) {
        final seedR = s * 0.028 * (rp / 0.14);
        canvas.drawCircle(
          center,
          seedR,
          Paint()..color = innerColor.withAlpha(220),
        );
      }

      const outerStart = -math.pi * 0.34;
      const outerSweepMax = math.pi * 1.66;
      final outerR = s * 0.345;
      final outerPaint = Paint()
        ..color = outerColor
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = s * 0.062;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: outerR),
        outerStart,
        outerSweepMax * rp,
        false,
        outerPaint,
      );

      const innerStart = -math.pi * 0.38;
      const innerSweepMax = math.pi * 1.54;
      final innerR = s * 0.215;
      final innerPaint = Paint()
        ..color = innerColor
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = s * 0.06;
      final innerP = ((rp - 0.06) / 0.94).clamp(0.0, 1.0);
      if (innerP > 0) {
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: innerR),
          innerStart,
          innerSweepMax * innerP,
          false,
          innerPaint,
        );
      }
    }

    // Impact ripple when dart lands
    if (rippleProgress > 0 && rippleProgress < 1) {
      final rr = s * (0.10 + rippleProgress * 0.34);
      final alpha = ((1.0 - rippleProgress) * 140).round().clamp(0, 255);
      canvas.drawCircle(
        center,
        rr,
        Paint()
          ..color = dartColor.withAlpha(alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.018,
      );
    }

    // Stage 2: Dart Arrival along 45-degree diagonal
    if (dartProgress > 0) {
      final dp = dartProgress.clamp(0.0, 1.0);
      final slide = (1.0 - dp) * s * 0.52;
      final offset = Offset(slide, -slide);

      final bullFade = ((dp - 0.15) / 0.85).clamp(0.0, 1.0);
      canvas.drawCircle(
        center,
        s * 0.102 * (0.7 + 0.3 * bullFade),
        Paint()..color = dartColor.withAlpha((bullFade * 255).round()),
      );

      canvas.save();
      canvas.translate(offset.dx, offset.dy);

      final shaftPaint = Paint()
        ..color = dartColor
        ..strokeCap = StrokeCap.round
        ..strokeWidth = s * 0.044;
      final tip = Offset(cx + s * 0.05, cy - s * 0.05);
      final tailBase = Offset(cx + s * 0.29, cy - s * 0.29);
      canvas.drawLine(tip, tailBase, shaftPaint);

      final fletch = Path()
        ..moveTo(cx + s * 0.24, cy - s * 0.24)
        ..lineTo(cx + s * 0.26, cy - s * 0.39)
        ..lineTo(cx + s * 0.36, cy - s * 0.48)
        ..lineTo(cx + s * 0.35, cy - s * 0.37)
        ..lineTo(cx + s * 0.46, cy - s * 0.36)
        ..lineTo(cx + s * 0.36, cy - s * 0.26)
        ..lineTo(cx + s * 0.24, cy - s * 0.24)
        ..close();
      canvas.drawPath(fletch, Paint()..color = dartColor);

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant RiodartMarkPainter old) =>
      old.darkBackground != darkBackground ||
      old.ringProgress != ringProgress ||
      old.dartProgress != dartProgress ||
      old.rippleProgress != rippleProgress;
}

class RiodartLogo extends StatelessWidget {
  final double size;
  final bool? forceDark;

  const RiodartLogo({super.key, this.size = 40, this.forceDark});

  @override
  Widget build(BuildContext context) {
    final isDark =
        forceDark ?? (Theme.of(context).brightness == Brightness.dark);
    final assetPath =
        isDark ? 'assets/images/logo_dark.png' : 'assets/images/logo_light.png';

    return Image.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => CustomPaint(
        size: Size.square(size),
        painter: RiodartMarkPainter(darkBackground: isDark),
      ),
    );
  }
}

/// 4-Stage vector opening sequence:
/// Ring Formation -> Dart Arrival -> Wordmark Formation ('O' in RIODART) -> Transition
class RiodartIntroAnimation extends StatefulWidget {
  final VoidCallback onCompleted;
  final Duration duration;

  const RiodartIntroAnimation({
    super.key,
    required this.onCompleted,
    this.duration = const Duration(milliseconds: 2650),
  });

  @override
  State<RiodartIntroAnimation> createState() => _RiodartIntroAnimationState();
}

class _RiodartIntroAnimationState extends State<RiodartIntroAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _fired = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: widget.duration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && !_fired) {
          _fired = true;
          widget.onCompleted();
        }
      })
      ..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final t = _ctrl.value;
        final ringP =
            Curves.easeInOutCubic.transform((t / 0.38).clamp(0.0, 1.0));
        final dartP =
            Curves.easeOutBack.transform(((t - 0.32) / 0.28).clamp(0.0, 1.0));
        final rippleP = ((t - 0.50) / 0.24).clamp(0.0, 1.0);
        final wordP =
            Curves.easeInOutCubic.transform(((t - 0.58) / 0.26).clamp(0.0, 1.0));
        final settleScale = 1.0 +
            0.03 * Curves.easeOut.transform(((t - 0.84) / 0.16).clamp(0.0, 1.0));

        final markSize = 148.0 + (40.0 - 148.0) * wordP;
        final wordWidth = 178.0 * wordP;

        final textStyle = TextStyle(
          color: textColor,
          fontSize: 34,
          fontWeight: FontWeight.w900,
          letterSpacing: 3.5,
          height: 1.0,
        );

        return Transform.scale(
          scale: settleScale,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (wordP > 0.02)
                ClipRect(
                  child: Align(
                    alignment: Alignment.centerRight,
                    widthFactor: wordP,
                    child: Opacity(
                      opacity: wordP.clamp(0.0, 1.0),
                      child: Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: Text('RI', style: textStyle),
                      ),
                    ),
                  ),
                ),
              SizedBox(
                width: markSize,
                height: markSize,
                child: CustomPaint(
                  painter: RiodartMarkPainter(
                    darkBackground: isDark,
                    ringProgress: ringP,
                    dartProgress: dartP.clamp(0.0, 1.15),
                    rippleProgress: rippleP,
                  ),
                ),
              ),
              if (wordP > 0.02)
                ClipRect(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    widthFactor: wordP,
                    child: Opacity(
                      opacity: wordP.clamp(0.0, 1.0),
                      child: SizedBox(
                        width: wordWidth > 120 ? 124 : wordWidth,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: Text(
                            'DART',
                            softWrap: false,
                            overflow: TextOverflow.clip,
                            style: textStyle,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
