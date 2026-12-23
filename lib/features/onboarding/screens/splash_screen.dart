import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/core/widgets/riodart_logo.dart';
import 'package:riodart/features/dashboard/screens/dashboard_screen.dart';
import 'package:riodart/features/onboarding/screens/onboarding_screen.dart';
import 'package:riodart/services/app_state.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _ringAnim;
  late final Animation<double> _dartAnim;
  late final Animation<double> _impactPulse;
  late final Animation<double> _wordmarkOpacity;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1750),
    );

    _ringAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.36, curve: Curves.easeOutCubic),
    );

    _dartAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.30, 0.62, curve: Curves.easeInExpo),
    );

    _impactPulse = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.08), weight: 45),
      TweenSequenceItem(tween: Tween(begin: 1.08, end: 1.0), weight: 55),
    ]).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.60, 0.78, curve: Curves.easeOut),
      ),
    );

    _wordmarkOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.66, 0.92, curve: Curves.easeOut),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _finishSplash();
      }
    });

    _controller.forward();
  }

  Future<void> _finishSplash() async {
    if (_navigated || !mounted) return;
    _navigated = true;

    final state = AppStateScope.of(context);
    await state.initializedFuture;
    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (!mounted) return;

    final Widget target = state.hasCompletedOnboarding
        ? const DashboardShellScreen()
        : const OnboardingScreen();

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, __, ___) => target,
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.darkBg : AppColors.lightBg;
    final subColor =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Scaffold(
      backgroundColor: bgColor,
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final showRipple =
                _controller.value >= 0.60 && _controller.value <= 0.88;
            final rippleProgress = showRipple
                ? ((_controller.value - 0.60) / 0.28).clamp(0.0, 1.0)
                : 0.0;

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    if (showRipple)
                      Container(
                        width: 112 + (rippleProgress * 64),
                        height: 112 + (rippleProgress * 64),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.coral.withAlpha(
                              ((1.0 - rippleProgress) * 140).round(),
                            ),
                            width: 2.5,
                          ),
                        ),
                      ),
                    Transform.scale(
                      scale: _impactPulse.value,
                      child: SizedBox(
                        width: 112,
                        height: 112,
                        child: CustomPaint(
                          painter: RiodartLogoPainter(
                            isDark: isDark,
                            ringProgress: _ringAnim.value,
                            dartProgress: _dartAnim.value,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Opacity(
                  opacity: _wordmarkOpacity.value,
                  child: Column(
                    children: [
                      const RiodartWordmark(fontSize: 28),
                      const SizedBox(height: 6),
                      Text(
                        'Study with a plan.',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: subColor,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
