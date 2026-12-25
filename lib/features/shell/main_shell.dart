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
    final journeyPromo = state.pendingJourneyPromotion;
    final streakBroken = state.pendingStreakBrokenDialog;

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
            )
          else if (journeyPromo != null)
            _JourneyPromotionOverlay(
              plan: journeyPromo,
              studyDays: state.journeyStudyDays,
              onDismiss: state.dismissJourneyPromotion,
            )
          else if (streakBroken)
            _StreakBrokenOverlay(
              onDismiss: state.dismissStreakBrokenDialog,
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

class _StreakBrokenOverlay extends StatelessWidget {
  final VoidCallback onDismiss;

  const _StreakBrokenOverlay({required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Positioned.fill(
      child: Material(
        color: Colors.black.withAlpha(150),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Container(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(90),
                      blurRadius: 30,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: AppColors.coral.withAlpha(isDark ? 38 : 24),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.local_fire_department_outlined,
                        color: AppColors.coral,
                        size: 30,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      "You Broke Your Streak. Let's Start Fresh",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Your streak has been reset to 0 days, while your cumulative Focus Journey days are safe.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: muted,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: onDismiss,
                        child: const Text('Start Fresh'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _JourneyPromotionOverlay extends StatelessWidget {
  final StudyPlanType plan;
  final int studyDays;
  final VoidCallback onDismiss;

  const _JourneyPromotionOverlay({
    required this.plan,
    required this.studyDays,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final icon = switch (plan) {
      StudyPlanType.focusBuilder => Icons.spa_rounded,
      StudyPlanType.focusDeveloper => Icons.trending_up_rounded,
      StudyPlanType.focusAchiever => Icons.local_fire_department_rounded,
      StudyPlanType.commonGround => Icons.emoji_events_rounded,
    };

    final message = plan == StudyPlanType.commonGround
        ? 'All paths meet here! You reached Common Ground after $studyDays study days.'
        : 'You completed $studyDays cumulative study days and unlocked ${plan.displayName}.';

    return Positioned.fill(
      child: Material(
        color: Colors.black.withAlpha(170),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 26),
              child: Container(
                padding: const EdgeInsets.fromLTRB(24, 26, 24, 22),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(26),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'JOURNEY MILESTONE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.8,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: accent.withAlpha(isDark ? 38 : 24),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, color: accent, size: 36),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      plan.displayName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: muted,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      plan.subtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: onDismiss,
                        child: const Text('Continue Journey'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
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
