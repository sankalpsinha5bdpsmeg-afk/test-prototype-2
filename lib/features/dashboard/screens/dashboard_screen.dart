import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/core/widgets/riodart_logo.dart';
import 'package:riodart/features/dashboard/widgets/ad_space_widget.dart';
import 'package:riodart/features/dashboard/widgets/floating_timer_widget.dart';
import 'package:riodart/features/dashboard/widgets/study_stats_banner.dart';
import 'package:riodart/features/dashboard/widgets/weekly_overview_section.dart';
import 'package:riodart/features/idnfls/idnfls_screen.dart';
import 'package:riodart/features/leaderboard/leaderboard_screen.dart';
import 'package:riodart/features/settings/settings_screen.dart';
import 'package:riodart/features/youtube/youtube_hub_screen.dart';
import 'package:riodart/services/app_state.dart';

class DashboardShellScreen extends StatefulWidget {
  const DashboardShellScreen({super.key});

  @override
  State<DashboardShellScreen> createState() => _DashboardShellScreenState();
}

class _DashboardShellScreenState extends State<DashboardShellScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool hasPopupOpen = state.overlayMode == TimerOverlayMode.card ||
        state.overlayMode == TimerOverlayMode.fullscreen;

    return PopScope(
      canPop: !hasPopupOpen &&
          state.currentDestination == AppDestination.dashboard &&
          !(_scaffoldKey.currentState?.isDrawerOpen ?? false),
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
          Navigator.of(context).pop();
          return;
        }
        if (state.overlayMode == TimerOverlayMode.fullscreen ||
            state.overlayMode == TimerOverlayMode.card) {
          state.setOverlayMode(TimerOverlayMode.pill);
          return;
        }
        if (state.currentDestination != AppDestination.dashboard) {
          state.setDestination(AppDestination.dashboard);
        }
      },
      child: Scaffold(
        key: _scaffoldKey,
        drawer: _RiodartMenuDrawer(isDark: isDark),
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(62),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  // Top-left: Hamburger Menu (Settings, Theme, Appearance)
                  IconButton(
                    tooltip: 'Menu & Settings',
                    onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                    icon: Icon(
                      Icons.menu_rounded,
                      size: 26,
                      color: isDark ? Colors.white : AppColors.lightNavy,
                    ),
                  ),
                  const Spacer(),
                  // Center: Crisp Ri🎯Dart Wordmark
                  GestureDetector(
                    onTap: () => state.setDestination(AppDestination.dashboard),
                    child: const RiodartWordmark(fontSize: 22),
                  ),
                  const Spacer(),
                  // Top-right: Account Popup Button
                  InkWell(
                    borderRadius: BorderRadius.circular(99),
                    onTap: () => _showAccountPopup(context, state),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppColors.timerPink, Color(0xFFFFD166)],
                        ),
                      ),
                      child: const Icon(
                        Icons.person_rounded,
                        size: 20,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
            ),
          ),
        ),
        body: Stack(
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: _buildBody(state),
            ),
            const FloatingTimerWidget(),
          ],
        ),
        bottomNavigationBar: _RiodartBottomNavBar(isDark: isDark),
      ),
    );
  }

  Widget _buildBody(AppState state) {
    switch (state.currentDestination) {
      case AppDestination.dashboard:
        return const _DashboardHomeContent(key: ValueKey('dashboard'));
      case AppDestination.idnfls:
        return const IdnflsScreen(key: ValueKey('idnfls'));
      case AppDestination.youtube:
        return const YoutubeHubScreen(key: ValueKey('youtube'));
      case AppDestination.leaderboard:
        return const LeaderboardScreen(key: ValueKey('leaderboard'));
      case AppDestination.settings:
        return const SettingsScreen(key: ValueKey('settings'));
    }
  }

  /// Polished Centered Account Popup Dialog (replaces bottom sheet)
  void _showAccountPopup(BuildContext context, AppState state) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF132633) : AppColors.lightSurface;
    final card = isDark ? const Color(0xFF0E1D27) : AppColors.lightCard;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: (isDark ? Colors.white : Colors.black).withAlpha(20),
          ),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [AppColors.timerPink, Color(0xFFFFD166)],
                        ),
                      ),
                      child: const Icon(
                        Icons.person_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Student Profile',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${state.studyPlan.displayName} • ${state.dailyGoalHours}h/day',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: accent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: card,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              state.formattedTotalStudyTime,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: accent,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Focused',
                              style: TextStyle(fontSize: 11.5, color: muted),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 30,
                        color: (isDark ? Colors.white : Colors.black)
                            .withAlpha(20),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              '${state.currentStudyBlockMinutes}m',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: accent,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Pomodoro',
                              style: TextStyle(fontSize: 11.5, color: muted),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 30,
                        color: (isDark ? Colors.white : Colors.black)
                            .withAlpha(20),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              '${state.totalCompletedSessions}',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: accent,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Sessions',
                              style: TextStyle(fontSize: 11.5, color: muted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (state.onboardingExams.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: state.onboardingExams
                          .map(
                            (e) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: accent.withAlpha(24),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                e,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: accent,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFC2EBD2),
                      foregroundColor: AppColors.darkBg,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(
                            content: Text('Feature Not Ready Yet'),
                          ),
                        );
                    },
                    child: const Text(
                      'Log in / Sync Account',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Top-left Hamburger Drawer holding Theme, Study Plan & Dashboard Appearance Settings
class _RiodartMenuDrawer extends StatelessWidget {
  final bool isDark;

  const _RiodartMenuDrawer({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final bg = isDark ? const Color(0xFF0E1D27) : AppColors.lightBg;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Drawer(
      backgroundColor: bg,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 8, 12, 16),
              child: Row(
                children: [
                  RiodartLogo(size: 34, showRoundedBox: true),
                  SizedBox(width: 12),
                  RiodartWordmark(fontSize: 21),
                ],
              ),
            ),
            const Divider(height: 1),
            const SizedBox(height: 8),
            SwitchListTile(
              secondary: Icon(
                state.isDarkMode
                    ? Icons.dark_mode_rounded
                    : Icons.light_mode_rounded,
              ),
              title: const Text(
                'Dark Mode',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              value: state.isDarkMode,
              onChanged: (_) => state.toggleTheme(),
            ),
            ListTile(
              leading: const Icon(Icons.school_rounded),
              title: const Text(
                'Study Plan',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                '${state.studyPlan.displayName} (${state.currentStudyBlockMinutes}m / ${state.currentBreakBlockMinutes}m)',
                style: TextStyle(fontSize: 12, color: muted),
              ),
              onTap: () {
                Navigator.pop(context);
                _showPlanSwitchDialog(context, state);
              },
            ),
            ListTile(
              leading: const Icon(Icons.tune_rounded),
              title: const Text(
                'Appearance & Settings',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                'Customize dashboard widgets & reset data',
                style: TextStyle(fontSize: 12, color: muted),
              ),
              onTap: () {
                Navigator.pop(context);
                state.setDestination(AppDestination.settings);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showPlanSwitchDialog(BuildContext context, AppState state) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Study Plan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: StudyPlanType.values.map((plan) {
            final selected = state.studyPlan == plan;
            return ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                plan.displayName,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                'Starts at ${plan.baseStudyMinutes}m study / ${plan.baseBreakMinutes}m break',
              ),
              trailing: selected
                  ? const Icon(Icons.check_circle_rounded,
                      color: AppColors.progressStart)
                  : null,
              onTap: () {
                state.setStudyPlan(plan);
                Navigator.pop(ctx);
              },
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _DashboardHomeContent extends StatelessWidget {
  const _DashboardHomeContent({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final s = state.settings;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
      children: [
        if (s.showStatsBanner) ...[
          const StudyStatsBanner(),
          const SizedBox(height: 14),
        ],
        if (s.showWeeklyOverview) ...[
          const WeeklyOverviewSection(),
          const SizedBox(height: 14),
        ],
        if (s.showAdSpace) const AdSpaceWidget(),
      ],
    );
  }
}

/// 5-slot Bottom Navigation: Dashboard (bottom-left), YouTube, Play/Pause, IDNFLS, Leaderboard
class _RiodartBottomNavBar extends StatelessWidget {
  final bool isDark;

  const _RiodartBottomNavBar({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final bgColor = isDark ? const Color(0xFF132633) : AppColors.lightSurface;
    final activeColor = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final inactiveColor =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final double centerSize = state.isTimerRunning ? 46 : 56;

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(
          top: BorderSide(
            color: (isDark ? Colors.white : Colors.black).withAlpha(18),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(
                icon: Icons.dashboard_rounded,
                label: 'Dashboard',
                selected: state.currentDestination == AppDestination.dashboard,
                activeColor: activeColor,
                inactiveColor: inactiveColor,
                onTap: () => state.setDestination(AppDestination.dashboard),
              ),
              _NavItem(
                icon: Icons.play_circle_outline_rounded,
                label: 'YouTube',
                selected: state.currentDestination == AppDestination.youtube,
                activeColor: activeColor,
                inactiveColor: inactiveColor,
                onTap: () => state.setDestination(AppDestination.youtube),
              ),
              // Central Play/Pause Study Button
              GestureDetector(
                onTap: state.toggleTimerRunning,
                onLongPress: () =>
                    state.setOverlayMode(TimerOverlayMode.card),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  width: centerSize,
                  height: centerSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [
                        AppColors.progressStart,
                        AppColors.progressEnd,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.progressStart.withAlpha(105),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(
                    state.isTimerRunning
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    size: state.isTimerRunning ? 24 : 30,
                    color: AppColors.darkBg,
                  ),
                ),
              ),
              _NavItem(
                icon: Icons.bolt_rounded,
                label: 'IDNFLS',
                selected: state.currentDestination == AppDestination.idnfls,
                activeColor: activeColor,
                inactiveColor: inactiveColor,
                onTap: () => state.setDestination(AppDestination.idnfls),
              ),
              _NavItem(
                icon: Icons.emoji_events_outlined,
                label: 'Rankings',
                selected:
                    state.currentDestination == AppDestination.leaderboard,
                activeColor: activeColor,
                inactiveColor: inactiveColor,
                onTap: () => state.setDestination(AppDestination.leaderboard),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final Color activeColor;
  final Color inactiveColor;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.inactiveColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? activeColor : inactiveColor;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
