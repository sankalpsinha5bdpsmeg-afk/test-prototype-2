import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/features/auth/screens/auth_flow_screen.dart';
import 'package:riodart/features/onboarding/screens/onboarding_screen.dart';
import 'package:riodart/features/shell/main_shell.dart';
import 'package:riodart/services/app_state.dart';
import 'package:riodart/widgets/riodart_logo.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _animDone = false;
  bool _navigated = false;

  void _onIntroDone() {
    if (_animDone) return;
    _animDone = true;
    _routeIfReady();
  }

  Future<void> _routeIfReady() async {
    if (_navigated || !mounted) return;
    final state = AppStateScope.of(context);
    await state.initializedFuture;
    if (_navigated || !mounted) return;
    _navigated = true;

    Widget target;
    if (state.isAuthenticated) {
      if (state.hasCompletedOnboarding) {
        await PendingOnboardingDraft.clear();
        target = const MainShell();
      } else {
        final applied = await PendingOnboardingDraft.applyIfPresent(state);
        target = applied
            ? const MainShell()
            : const OnboardingScreen(isAlreadyAuthenticated: true);
      }
    } else {
      target = const OnboardingScreen(isAlreadyAuthenticated: false);
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 520),
        pageBuilder: (_, __, ___) => target,
        transitionsBuilder: (_, animation, __, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkBg : AppColors.lightBg;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;

    return Scaffold(
      backgroundColor: bg,
      body: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.1),
                  radius: 0.9,
                  colors: [
                    accent.withAlpha(isDark ? 34 : 26),
                    bg,
                  ],
                ),
              ),
            ),
          ),
          Center(
            child: RiodartIntroAnimation(onCompleted: _onIntroDone),
          ),
        ],
      ),
    );
  }
}
