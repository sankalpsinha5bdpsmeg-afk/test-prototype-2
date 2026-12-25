import 'dart:math' as math;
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
import 'package:riodart/services/sword_engine.dart';
import 'package:riodart/widgets/sword_emblem.dart';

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
    final celebrationRank = state.pendingSwordCelebration;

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
          if (celebrationRank != null)
            _SwordCelebrationOverlay(
              rank: celebrationRank,
              onDismiss: state.dismissSwordCelebration,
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

class _SwordCelebrationOverlay extends StatefulWidget {
  final SwordRank rank;
  final VoidCallback onDismiss;

  const _SwordCelebrationOverlay({
    required this.rank,
    required this.onDismiss,
  });

  @override
  State<_SwordCelebrationOverlay> createState() =>
      _SwordCelebrationOverlayState();
}

class _SwordCelebrationOverlayState extends State<_SwordCelebrationOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _burst;

  @override
  void initState() {
    super.initState();
    HapticFeedback.heavyImpact();
    _burst = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..forward();
  }

  @override
  void dispose() {
    _burst.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rank = widget.rank;
    return Positioned.fill(
      child: Material(
        color: Colors.transparent,
        child: Stack(
          children: [
            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Container(color: Colors.black.withAlpha(196)),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _burst,
                  builder: (_, __) => CustomPaint(
                    painter: _SparkBurstPainter(
                      progress: _burst.value,
                      accent: rank.accent,
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 26),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                    decoration: BoxDecoration(
                      color: AppColors.darkSurface,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'NEW SWORD UNLOCKED',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2.0,
                            color: rank.accent,
                          ),
                        ),
                        const SizedBox(height: 18),
                        SwordEmblem(
                          rank: rank,
                          size: 172,
                          animate: false,
                          continuousSpin: true,
                          scale: 1.46,
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Lv ${rank.level} · ${rank.name}',
                          style: const TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.w900,
                            color: AppColors.darkTextPrimary,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          rank.title,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: rank.accent,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          rank.perkSummary,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.darkTextSecondary,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: widget.onDismiss,
                            style: FilledButton.styleFrom(
                              backgroundColor: rank.accent,
                              foregroundColor: const Color(0xFF0A1418),
                            ),
                            child: const Text('Claim & Continue'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SparkBurstPainter extends CustomPainter {
  final double progress;
  final Color accent;

  const _SparkBurstPainter({
    required this.progress,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.44);
    final p = Curves.easeOutCubic.transform(progress.clamp(0.0, 1.0).toDouble());
    final fade = (1.0 - (progress * 0.85)).clamp(0.0, 1.0).toDouble();
    final maxR = math.min(size.width, size.height) * 0.48;
    const count = 24;

    for (int i = 0; i < count; i++) {
      final angle = (i / count) * math.pi * 2;
      final speed = (i.isEven ? 1.0 : 0.68);
      final r = 30.0 + maxR * p * speed;
      final pos = Offset(c.dx + math.cos(angle) * r, c.dy + math.sin(angle) * r);
      final color = i % 3 == 0
          ? AppColors.gold
          : (i % 3 == 1 ? accent : AppColors.darkMint);
      canvas.drawCircle(
        pos,
        (i.isEven ? 4.2 : 2.8) * (1.0 - p * 0.45),
        Paint()..color = color.withAlpha((fade * 220).round()),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SparkBurstPainter old) =>
      old.progress != progress;
}
