import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';

/// Displays the actual rasterized SVG brand mark matched to light/dark theme.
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
      filterQuality: FilterQuality.high,
      errorBuilder: (_, __, ___) => Icon(
        Icons.track_changes_rounded,
        size: size,
        color: AppColors.coral,
      ),
    );
  }
}

/// Editorial brand reveal using the actual Riodart SVG mark:
/// 1) Precision hairline compass arc draws + actual mark wipes cleanly into focus
/// 2) Mark glides smoothly into horizontal lockup position (exact text-measured center)
/// 3) Wordmark "Riodart" rises behind a baseline mask with subtle kinetic kerning
/// 4) Hairline rule extends quietly beneath with "DARKVOYAGER LABS" studio mark
class RiodartIntroAnimation extends StatefulWidget {
  final VoidCallback onCompleted;
  final Duration duration;

  const RiodartIntroAnimation({
    super.key,
    required this.onCompleted,
    this.duration = const Duration(milliseconds: 1950),
  });

  @override
  State<RiodartIntroAnimation> createState() => _RiodartIntroAnimationState();
}

class _RiodartIntroAnimationState extends State<RiodartIntroAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _fired = false;

  static const Cubic _quintOut = Cubic(0.22, 1.0, 0.36, 1.0);
  static const Cubic _editorialGlide = Cubic(0.65, 0.0, 0.35, 1.0);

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
    final ink = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;

    const markSize = 46.0;
    const gap = 12.0;

    final wordStyle = TextStyle(
      color: ink,
      fontSize: 34,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.9,
      height: 1.0,
    );

    final tp = TextPainter(
      text: TextSpan(text: 'Riodart', style: wordStyle),
      textDirection: TextDirection.ltr,
    )..layout();

    final lockupW = markSize + gap + tp.width;
    final centerShiftX = (lockupW - markSize) / 2.0;

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final t = _ctrl.value;

        final arcDraw = _quintOut.transform((t / 0.28).clamp(0.0, 1.0));
        final arcFade =
            1.0 - Curves.easeIn.transform(((t - 0.24) / 0.16).clamp(0.0, 1.0));

        final markIn = _quintOut.transform(((t - 0.04) / 0.30).clamp(0.0, 1.0));
        final glideP =
            _editorialGlide.transform(((t - 0.32) / 0.32).clamp(0.0, 1.0));
        final wordRise =
            _quintOut.transform(((t - 0.44) / 0.32).clamp(0.0, 1.0));
        final ruleP = _quintOut.transform(((t - 0.62) / 0.24).clamp(0.0, 1.0));
        final studioP =
            _quintOut.transform(((t - 0.68) / 0.20).clamp(0.0, 1.0));
        final exitLift =
            Curves.easeInCubic.transform(((t - 0.90) / 0.10).clamp(0.0, 1.0));

        final markX = centerShiftX * (1.0 - glideP);
        final markScale = 1.24 - (0.24 * glideP);
        final kerning = -0.9 + (1.4 * (1.0 - wordRise));

        return Opacity(
          opacity: (1.0 - exitLift).clamp(0.0, 1.0).toDouble(),
          child: Transform.translate(
            offset: Offset(0, -10.0 * exitLift),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: lockupW,
                  height: 76,
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    clipBehavior: Clip.none,
                    children: [
                      // Hairline architectural compass ring (fades cleanly once mark locks in)
                      if (arcFade > 0.01)
                        Positioned(
                          left: markX - 18,
                          top: (76 - (markSize + 36)) / 2,
                          child: Opacity(
                            opacity: arcFade.clamp(0.0, 1.0).toDouble(),
                            child: CustomPaint(
                              size: const Size.square(markSize + 36),
                              painter: _ReticleArcPainter(
                                progress: arcDraw,
                                strokeColor: ink.withAlpha(56),
                                tickColor: accent.withAlpha(150),
                              ),
                            ),
                          ),
                        ),

                      // Actual SVG-rasterized brand mark with crisp vertical mask reveal
                      Positioned(
                        left: markX,
                        child: Transform.scale(
                          scale: markScale,
                          child: Opacity(
                            opacity: markIn.clamp(0.0, 1.0).toDouble(),
                            child: ClipRect(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                heightFactor: (0.25 + 0.75 * markIn)
                                    .clamp(0.0, 1.0)
                                    .toDouble(),
                                child: const RiodartLogo(size: markSize),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Baseline-masked editorial wordmark reveal
                      Positioned(
                        left: markSize + gap,
                        child: ClipRect(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Transform.translate(
                              offset: Offset(0, 26.0 * (1.0 - wordRise)),
                              child: Opacity(
                                opacity: wordRise.clamp(0.0, 1.0).toDouble(),
                                child: Text(
                                  'Riodart',
                                  style: wordStyle.copyWith(
                                    letterSpacing: kerning,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Precision hairline rule
                SizedBox(
                  width: lockupW,
                  height: 1.0,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: ruleP.clamp(0.0, 1.0).toDouble(),
                      child: Container(
                        height: 0.8,
                        color: ink.withAlpha(isDark ? 36 : 44),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 9),

                // Quiet studio signature
                Opacity(
                  opacity: (studioP * 0.62).clamp(0.0, 1.0).toDouble(),
                  child: Transform.translate(
                    offset: Offset(0, 4.0 * (1.0 - studioP)),
                    child: Text(
                      AppConstants.studioLabel,
                      style: TextStyle(
                        color: muted,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2.8,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ReticleArcPainter extends CustomPainter {
  final double progress;
  final Color strokeColor;
  final Color tickColor;

  const _ReticleArcPainter({
    required this.progress,
    required this.strokeColor,
    required this.tickColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2 - 2;
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0.0, 1.0).toDouble(),
      false,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );

    if (progress > 0.4) {
      final tickP = ((progress - 0.4) / 0.6).clamp(0.0, 1.0).toDouble();
      final tickLen = 4.0 * tickP;
      final paint = Paint()
        ..color = tickColor
        ..strokeWidth = 1.0;
      canvas.drawLine(Offset(c.dx, 0), Offset(c.dx, tickLen), paint);
      canvas.drawLine(
        Offset(c.dx, size.height),
        Offset(c.dx, size.height - tickLen),
        paint,
      );
      canvas.drawLine(Offset(0, c.dy), Offset(tickLen, c.dy), paint);
      canvas.drawLine(
        Offset(size.width, c.dy),
        Offset(size.width - tickLen, c.dy),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ReticleArcPainter old) =>
      old.progress != progress;
}
