import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/features/auth/screens/auth_flow_screen.dart';
import 'package:riodart/features/auth/screens/permissions_setup_screen.dart';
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
      final showLoginPerms =
          await PendingOnboardingDraft.consumePendingLoginPermissions();
      if (state.hasCompletedOnboarding) {
        await PendingOnboardingDraft.clear();
        target = showLoginPerms
            ? const PermissionsSetupScreen()
            : const MainShell();
      } else {
        final applied = await PendingOnboardingDraft.applyIfPresent(state);
        if (applied) {
          target = const MainShell();
        } else if (showLoginPerms && state.account.displayName.isNotEmpty) {
          target = const PermissionsSetupScreen();
        } else {
          target = const OnboardingScreen(isAlreadyAuthenticated: true);
        }
      }
    } else {
      target = const OnboardingScreen(isAlreadyAuthenticated: false);
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 360),
        pageBuilder: (_, __, ___) => target,
        transitionsBuilder: (_, animation, __, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
      body: Center(
        child: RiodartIntroAnimation(onCompleted: _onIntroDone),
      ),
    );
  }
}
