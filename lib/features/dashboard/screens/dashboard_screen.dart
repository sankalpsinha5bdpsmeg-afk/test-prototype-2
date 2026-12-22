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

class DashboardShellScreen extends StatelessWidget {
  const DashboardShellScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(62),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                // 3.1 Left: Riodart logo/wordmark navigating home
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => state.setDestination(AppDestination.dashboard),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                    child: RiodartWordmark(fontSize: 22),
                  ),
                ),
                const Spacer(),
                // 3.1 Right: Account button
                InkWell(
                  borderRadius: BorderRadius.circular(99),
                  onTap: () => _showAccountSheet(context, state),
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
          // Floating 3D Timer Card / Mini Pill / Fullscreen
          const FloatingTimerWidget(),
        ],
      ),
      // 3.5 Five-Destination Bottom Navigation
      bottomNavigationBar: _RiodartBottomNavBar(isDark: isDark),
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

  void _showAccountSheet(BuildContext context, AppState state) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: AppColors.coral,
                  child: Icon(Icons.person_rounded, color: Colors.white),
                ),
                title: Text(
                  'Riodart Scholar',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text('Free Tier • Active Streak'),
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  state.isDarkMode
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_rounded,
                ),
                title: Text(
                  state.isDarkMode ? 'Switch to Light Mode' : 'Switch to Dark Mode',
                ),
                onTap: () {
                  state.toggleTheme();
                  Navigator.pop(ctx);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.tune_rounded),
                title: const Text('Customize Dashboard Appearance'),
                onTap: () {
                  Navigator.pop(ctx);
                  state.setDestination(AppDestination.settings);
                },
              ),
            ],
          ),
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

class _RiodartBottomNavBar extends StatelessWidget {
  final bool isDark;

  const _RiodartBottomNavBar({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final bgColor = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final activeColor = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final inactiveColor =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    // Pause button smoothly becomes smaller when the timer is running
    final double centerSize = state.isTimerRunning ? 46 : 58;

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(
          top: BorderSide(
            color: (isDark ? Colors.white : Colors.black).withAlpha(22),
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
                icon: Icons.bolt_rounded,
                label: 'IDNFLS',
                selected: state.currentDestination == AppDestination.idnfls,
                activeColor: activeColor,
                inactiveColor: inactiveColor,
                onTap: () => state.setDestination(
                  state.currentDestination == AppDestination.idnfls
                      ? AppDestination.dashboard
                      : AppDestination.idnfls,
                ),
              ),
              _NavItem(
                icon: Icons.play_circle_outline_rounded,
                label: 'YouTube',
                selected: state.currentDestination == AppDestination.youtube,
                activeColor: activeColor,
                inactiveColor: inactiveColor,
                onTap: () => state.setDestination(
                  state.currentDestination == AppDestination.youtube
                      ? AppDestination.dashboard
                      : AppDestination.youtube,
                ),
              ),

              // Central Study Button (Primary Action)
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
                        color: AppColors.progressStart.withAlpha(110),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(
                    state.isTimerRunning
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    size: state.isTimerRunning ? 24 : 32,
                    color: AppColors.darkBg,
                  ),
                ),
              ),

              _NavItem(
                icon: Icons.emoji_events_outlined,
                label: 'Rankings',
                selected:
                    state.currentDestination == AppDestination.leaderboard,
                activeColor: activeColor,
                inactiveColor: inactiveColor,
                onTap: () => state.setDestination(
                  state.currentDestination == AppDestination.leaderboard
                      ? AppDestination.dashboard
                      : AppDestination.leaderboard,
                ),
              ),
              _NavItem(
                icon: Icons.settings_outlined,
                label: 'Settings',
                selected: state.currentDestination == AppDestination.settings,
                activeColor: activeColor,
                inactiveColor: inactiveColor,
                onTap: () => state.setDestination(
                  state.currentDestination == AppDestination.settings
                      ? AppDestination.dashboard
                      : AppDestination.settings,
                ),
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
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 23),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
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
