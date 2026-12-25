import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/features/blocker/screens/idnfls_screen.dart';
import 'package:riodart/features/dashboard/screens/dashboard_screen.dart';
import 'package:riodart/features/dashboard/widgets/floating_timer_overlay.dart';
import 'package:riodart/features/leaderboard/screens/leaderboard_screen.dart';
import 'package:riodart/features/settings/settings_screen.dart';
import 'package:riodart/features/youtube/screens/youtube_hub_screen.dart';
import 'package:riodart/services/ad_service.dart';
import 'package:riodart/services/app_state.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key});

  static const _items = <_NavItem>[
    _NavItem(AppDestination.dashboard, Icons.home_rounded, 'Home'),
    _NavItem(AppDestination.idnfls, Icons.science_rounded, 'IDNFLS'),
    _NavItem(AppDestination.youtube, Icons.play_lesson_rounded, 'Hub'),
    _NavItem(AppDestination.leaderboard, Icons.leaderboard_rounded, 'Ranks'),
    _NavItem(AppDestination.settings, Icons.tune_rounded, 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final barBg = isDark
        ? AppColors.darkSurface.withAlpha(228)
        : AppColors.lightSurface.withAlpha(238);
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final pages = const [
      DashboardScreen(),
      IdnflsScreen(),
      YoutubeHubScreen(),
      LeaderboardScreen(),
      SettingsScreen(),
    ];

    final idx = state.currentDestination.index.clamp(0, pages.length - 1);
    final isFullscreenTimer =
        state.overlayMode == TimerOverlayMode.fullscreen;

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          IndexedStack(index: idx, children: pages),
          const FloatingTimerOverlay(),
          if (!isFullscreenTimer)
            Positioned(
              left: 16,
              right: 16,
              bottom: 14 + MediaQuery.paddingOf(context).bottom,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: BoxDecoration(
                      color: barBg,
                      borderRadius: BorderRadius.circular(99),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(isDark ? 105 : 24),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: _items.map((item) {
                        final active = state.currentDestination == item.dest;
                        return Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              final enteringIdnfls =
                                  item.dest == AppDestination.idnfls &&
                                      state.currentDestination !=
                                          AppDestination.idnfls;
                              state.setDestination(item.dest);
                              if (enteringIdnfls) {
                                AdService.showInterstitialIfReady();
                              }
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              curve: Curves.easeOutCubic,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: active
                                    ? accent.withAlpha(isDark ? 42 : 28)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    item.icon,
                                    size: 21,
                                    color: active ? accent : muted,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.label,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: active
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      color: active ? accent : muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _NavItem {
  final AppDestination dest;
  final IconData icon;
  final String label;

  const _NavItem(this.dest, this.icon, this.label);
}
