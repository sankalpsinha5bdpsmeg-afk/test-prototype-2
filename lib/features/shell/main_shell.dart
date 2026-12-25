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
            _SwordReliquaryOverlay(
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

/// Option B + 2 + Extra Polish:
/// Floating Forged Reliquary Chest over a blurred & dimmed backdrop -> tap to
/// shake, crack, burst with rays/sparks (plus golden halo for Eternal) -> unveil
/// the enlarged diagonal sword with a periodic metallic sheen sweep.
class _SwordReliquaryOverlay extends StatefulWidget {
  final SwordRank rank;
  final VoidCallback onDismiss;

  const _SwordReliquaryOverlay({
    required this.rank,
    required this.onDismiss,
  });

  @override
  State<_SwordReliquaryOverlay> createState() => _SwordReliquaryOverlayState();
}

class _SwordReliquaryOverlayState extends State<_SwordReliquaryOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _floatCtrl;
  late final AnimationController _promptCtrl;
  late final AnimationController _breakCtrl;
  late final AnimationController _revealCtrl;

  bool _opening = false;
  bool _revealed = false;

  @override
  void initState() {
    super.initState();
    HapticFeedback.mediumImpact();
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _promptCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..repeat(reverse: true);
    _breakCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          HapticFeedback.heavyImpact();
          setState(() => _revealed = true);
          _revealCtrl.forward(from: 0);
        }
      });
    _revealCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
  }

  @override
  void dispose() {
    _floatCtrl.dispose();
    _promptCtrl.dispose();
    _breakCtrl.dispose();
    _revealCtrl.dispose();
    super.dispose();
  }

  void _onChestTap() {
    if (_opening || _revealed) return;
    HapticFeedback.lightImpact();
    setState(() => _opening = true);
    _breakCtrl.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final rank = widget.rank;
    final isEternal = rank.level == 10;
    final glowColor = isEternal ? AppColors.gold : rank.accent;

    return Positioned.fill(
      child: Material(
        color: Colors.transparent,
        child: Stack(
          children: [
            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
              child: Container(color: Colors.black.withAlpha(206)),
            ),
            if (_opening || _revealed)
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: Listenable.merge([_breakCtrl, _revealCtrl]),
                    builder: (_, __) => CustomPaint(
                      painter: _ReliquaryBurstPainter(
                        breakProgress: _breakCtrl.value,
                        revealProgress: _revealCtrl.value,
                        revealed: _revealed,
                        accent: rank.accent,
                        isEternal: isEternal,
                      ),
                    ),
                  ),
                ),
              ),
            SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 340),
                    switchInCurve: Curves.easeOutBack,
                    child: _revealed
                        ? _buildRevealedCard(rank, glowColor, isEternal)
                        : _buildChestStage(rank, glowColor),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChestStage(SwordRank rank, Color glowColor) {
    return GestureDetector(
      key: const ValueKey('chest_stage'),
      behavior: HitTestBehavior.opaque,
      onTap: _onChestTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'RANK ASCENDED',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 2.2,
              color: glowColor,
            ),
          ),
          const SizedBox(height: 18),
          AnimatedBuilder(
            animation: Listenable.merge([_floatCtrl, _breakCtrl]),
            builder: (_, __) {
              final bob = (-7.0 +
                      14.0 *
                          Curves.easeInOutSine.transform(_floatCtrl.value)) *
                  (1.0 - _breakCtrl.value);
              final b = _breakCtrl.value;
              final shakeX = _opening
                  ? math.sin(b * math.pi * 16) * (12.0 * (1.0 - b * 0.55))
                  : 0.0;
              final tilt = _opening
                  ? math.sin(b * math.pi * 12) * (0.06 * (1.0 - b * 0.5))
                  : 0.0;
              final lidLift = b > 0.55
                  ? Curves.easeInCubic.transform((b - 0.55) / 0.45) * -44.0
                  : 0.0;
              final lidFade = b > 0.65
                  ? (1.0 - ((b - 0.65) / 0.35)).clamp(0.0, 1.0)
                  : 1.0;

              return Transform.translate(
                offset: Offset(shakeX, bob),
                child: Transform.rotate(
                  angle: tilt,
                  child: SizedBox(
                    width: 224,
                    height: 196,
                    child: CustomPaint(
                      painter: _ForgedReliquaryPainter(
                        accent: rank.accent,
                        glowColor: glowColor,
                        crackIntensity: _opening ? b : 0.22,
                        lidLift: lidLift,
                        lidAlpha: lidFade,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          const Text(
            'A New Blade Awaits.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: AppColors.darkTextPrimary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Lv ${rank.level} · ${rank.name}',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: glowColor,
            ),
          ),
          const SizedBox(height: 16),
          AnimatedBuilder(
            animation: _promptCtrl,
            builder: (_, child) => Opacity(
              opacity: _opening
                  ? 0.45
                  : (0.45 + 0.55 * _promptCtrl.value).clamp(0.0, 1.0),
              child: child,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: glowColor.withAlpha(28),
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: glowColor.withAlpha(110)),
              ),
              child: Text(
                _opening ? 'Breaking the seal...' : 'Tap the chest to open',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: glowColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRevealedCard(SwordRank rank, Color glowColor, bool isEternal) {
    return Container(
      key: const ValueKey('revealed_stage'),
      padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: glowColor.withAlpha(95)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            isEternal ? 'ETERNAL ASCENSION' : 'RANK ASCENDED',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 2.0,
              color: glowColor,
            ),
          ),
          const SizedBox(height: 16),
          AnimatedBuilder(
            animation: _revealCtrl,
            builder: (_, child) {
              final p = Curves.easeOutBack.transform(
                _revealCtrl.value.clamp(0.0, 1.0),
              );
              return Transform.translate(
                offset: Offset(0, (1.0 - p) * 28),
                child: Transform.scale(
                  scale: (0.72 + 0.28 * p).clamp(0.0, 1.2),
                  child: child,
                ),
              );
            },
            child: SwordEmblem(
              rank: rank,
              size: 176,
              animate: false,
              continuousSpin: true,
              scale: 1.46,
              sheenSweep: true,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Rank Ascended: ${rank.name}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w900,
              color: AppColors.darkTextPrimary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Lv ${rank.level} · ${rank.title}',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: glowColor,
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
                backgroundColor: glowColor,
                foregroundColor: const Color(0xFF0A1418),
              ),
              child: const Text('Claim Blade'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ForgedReliquaryPainter extends CustomPainter {
  final Color accent;
  final Color glowColor;
  final double crackIntensity;
  final double lidLift;
  final double lidAlpha;

  const _ForgedReliquaryPainter({
    required this.accent,
    required this.glowColor,
    required this.crackIntensity,
    required this.lidLift,
    required this.lidAlpha,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final bodyRect = Rect.fromLTWH(20, 74, size.width - 40, size.height - 88);

    // Forge glow underneath
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, size.height - 10),
        width: size.width * 0.82,
        height: 28,
      ),
      Paint()
        ..color = glowColor.withAlpha(
          (60 + crackIntensity * 120).round().clamp(0, 255),
        ),
    );

    // Chest body (chamfered iron + bronze trim)
    final bodyRRect = RRect.fromRectAndCorners(
      bodyRect,
      bottomLeft: const Radius.circular(18),
      bottomRight: const Radius.circular(18),
    );
    canvas.drawRRect(
      bodyRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF28303A), Color(0xFF141A20)],
        ).createShader(bodyRect),
    );
    canvas.drawRRect(
      bodyRRect,
      Paint()
        ..color = const Color(0xFFB48746)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    // Vertical iron straps + rivets
    for (final xOff in [-56.0, 56.0]) {
      final strap = Rect.fromLTWH(cx + xOff - 8, 74, 16, bodyRect.height);
      canvas.drawRect(strap, Paint()..color = const Color(0xFF394452));
      for (final ry in [92.0, 128.0, 162.0]) {
        canvas.drawCircle(
          Offset(cx + xOff, ry),
          2.6,
          Paint()..color = const Color(0xFFD9AE68),
        );
      }
    }

    // Glowing cracks leaking from the seam
    final crackPaint = Paint()
      ..color = glowColor.withAlpha(
        (90 + crackIntensity * 165).round().clamp(0, 255),
      )
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6 + crackIntensity * 2.2
      ..strokeCap = StrokeCap.round;
    final crackPath = Path()
      ..moveTo(cx - 26, 78)
      ..lineTo(cx - 12, 102)
      ..lineTo(cx - 22, 126)
      ..moveTo(cx + 28, 78)
      ..lineTo(cx + 10, 108)
      ..lineTo(cx + 20, 134);
    canvas.drawPath(crackPath, crackPaint);

    // Center lock emblem
    canvas.drawCircle(
      Offset(cx, 78),
      15,
      Paint()..color = const Color(0xFF222933),
    );
    canvas.drawCircle(
      Offset(cx, 78),
      15,
      Paint()
        ..color = glowColor.withAlpha(190)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );

    // Lifting domed lid
    canvas.save();
    canvas.translate(0, lidLift);
    final lidRect = Rect.fromLTWH(14, 24, size.width - 28, 56);
    final lidRRect = RRect.fromRectAndCorners(
      lidRect,
      topLeft: const Radius.circular(28),
      topRight: const Radius.circular(28),
    );
    canvas.drawRRect(
      lidRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3A4554), Color(0xFF1A222B)],
        ).createShader(lidRect)
        ..color = Color.fromRGBO(255, 255, 255, lidAlpha),
    );
    canvas.drawRRect(
      lidRRect,
      Paint()
        ..color = const Color(0xFFC99B55).withAlpha((lidAlpha * 255).round())
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ForgedReliquaryPainter old) =>
      old.crackIntensity != crackIntensity ||
      old.lidLift != lidLift ||
      old.lidAlpha != lidAlpha ||
      old.glowColor != glowColor;
}

class _ReliquaryBurstPainter extends CustomPainter {
  final double breakProgress;
  final double revealProgress;
  final bool revealed;
  final Color accent;
  final bool isEternal;

  const _ReliquaryBurstPainter({
    required this.breakProgress,
    required this.revealProgress,
    required this.revealed,
    required this.accent,
    required this.isEternal,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.45);
    final rayColor = isEternal ? AppColors.gold : accent;

    // Brief shatter flash
    if (!revealed && breakProgress > 0.65) {
      final flash = ((breakProgress - 0.65) / 0.35).clamp(0.0, 1.0);
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = rayColor.withAlpha((flash * 95).round()),
      );
    }

    // Radial light rays + Eternal golden halo
    final p = revealed
        ? (1.0 - revealProgress * 0.45).clamp(0.35, 1.0)
        : breakProgress.clamp(0.0, 1.0);
    final maxR = math.min(size.width, size.height) * 0.56;
    const rays = 14;
    for (int i = 0; i < rays; i++) {
      final angle = (i / rays) * math.pi * 2 + (revealProgress * 0.22);
      final len = maxR * (0.45 + 0.55 * p);
      final end = Offset(c.dx + math.cos(angle) * len, c.dy + math.sin(angle) * len);
      canvas.drawLine(
        c,
        end,
        Paint()
          ..color = rayColor.withAlpha((p * 95).round().clamp(0, 255))
          ..strokeWidth = isEternal ? 7.5 : 5.0
          ..strokeCap = StrokeCap.round,
      );
    }

    if (isEternal && revealed) {
      canvas.drawCircle(
        c,
        118 + 26 * math.sin(revealProgress * math.pi),
        Paint()
          ..color = AppColors.gold.withAlpha(64)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6,
      );
    }

    // Floating embers / sparks
    final sparkP = revealed
        ? Curves.easeOutCubic.transform(revealProgress.clamp(0.0, 1.0))
        : breakProgress.clamp(0.0, 1.0);
    final fade = (1.0 - sparkP * 0.85).clamp(0.0, 1.0);
    const count = 24;
    for (int i = 0; i < count; i++) {
      final angle = (i / count) * math.pi * 2;
      final speed = i.isEven ? 1.0 : 0.68;
      final r = 28.0 + maxR * 0.85 * sparkP * speed;
      final pos = Offset(c.dx + math.cos(angle) * r, c.dy + math.sin(angle) * r);
      final col = isEternal || i % 3 == 0 ? AppColors.gold : accent;
      canvas.drawCircle(
        pos,
        (i.isEven ? 4.4 : 2.8) * (1.0 - sparkP * 0.4),
        Paint()..color = col.withAlpha((fade * 225).round()),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ReliquaryBurstPainter old) =>
      old.breakProgress != breakProgress ||
      old.revealProgress != revealProgress ||
      old.revealed != revealed;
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
