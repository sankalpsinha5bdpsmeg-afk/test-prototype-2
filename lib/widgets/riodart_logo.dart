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

/// Restrained, clean launch transition using the actual Riodart logo asset.
class RiodartIntroAnimation extends StatefulWidget {
  final VoidCallback onCompleted;
  final Duration duration;

  const RiodartIntroAnimation({
    super.key,
    required this.onCompleted,
    this.duration = const Duration(milliseconds: 1200),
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
      builder: (_, __) {
        final t = _ctrl.value;
        final fade = Curves.easeOutCubic.transform((t / 0.55).clamp(0.0, 1.0));
        final scale = 0.90 + 0.10 * fade;
        final textFade =
            Curves.easeOutCubic.transform(((t - 0.22) / 0.45).clamp(0.0, 1.0));

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Opacity(
              opacity: fade,
              child: Transform.scale(
                scale: scale,
                child: const RiodartLogo(size: 88),
              ),
            ),
            const SizedBox(height: 16),
            Opacity(
              opacity: textFade,
              child: Text(
                'Riodart',
                style: TextStyle(
                  color: textColor,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
