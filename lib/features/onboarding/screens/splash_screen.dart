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
  late final AnimationController _ctrl;
  late final Animation<double> _rings;
  late final Animation<double> _dart;
  late final Animation<double> _guide;
  late final Animation<double> _settle;
  late final Animation<double> _textFade;
  late final Animation<Offset> _textSlide;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1380),
    );

    _rings = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.0, 0.42, curve: Curves.easeOutQuart),
    );
    _guide = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 35),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 65),
    ]).animate(CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.24, 0.62),
    ));
    _dart = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.32, 0.56, curve: Curves.easeInCubic),
    );
    _settle = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.96), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 0.96, end: 1.0), weight: 70),
    ]).animate(CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.55, 0.72, curve: Curves.easeOut),
    ));
    _textFade = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.60, 0.90, curve: Curves.easeOut),
    );
    _textSlide = Tween<Offset>(
      begin: const Offset(0, 0.14),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.60, 0.90, curve: Curves.easeOutCubic),
    ));

    _ctrl.addStatusListener((s) {
      if (s == AnimationStatus.completed) _proceed();
    });
    _ctrl.forward();
  }

  Future<void> _proceed() async {
    if (_done || !mounted) return;
    _done = true;
    final state = AppStateScope.of(context);
    await state.initializedFuture;
    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (!mounted) return;

    final Widget dest = state.hasCompletedOnboarding
        ? const DashboardShellScreen()
        : const OnboardingScreen();

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 340),
        pageBuilder: (_, __, ___) => dest,
        transitionsBuilder: (_, a, __, child) =>
            FadeTransition(opacity: a, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
      body: Center(
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Transform.scale(
                scale: _settle.value,
                child: SizedBox(
                  width: 84,
                  height: 84,
                  child: CustomPaint(
                    painter: RiodartLogoPainter(
                      isDark: isDark,
                      ringProgress: _rings.value,
                      dartProgress: _dart.value,
                      guideOpacity: _guide.value,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              SlideTransition(
                position: _textSlide,
                child: Opacity(
                  opacity: _textFade.value,
                  child: Column(
                    children: [
                      const RiodartWordmark(fontSize: 25),
                      const SizedBox(height: 6),
                      Text(
                        'DISCIPLINE INSTRUMENT',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.8,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
