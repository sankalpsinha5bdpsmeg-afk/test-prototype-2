import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/core/widgets/riodart_logo.dart';
import 'package:riodart/features/auth/screens/auth_flow_screen.dart';
import 'package:riodart/features/dashboard/widgets/ad_space_widget.dart';
import 'package:riodart/features/dashboard/widgets/floating_timer_widget.dart';
import 'package:riodart/features/dashboard/widgets/study_stats_banner.dart';
import 'package:riodart/features/dashboard/widgets/sword_ranks_sheet.dart';
import 'package:riodart/features/dashboard/widgets/weekly_overview_section.dart';
import 'package:riodart/features/idnfls/idnfls_screen.dart';
import 'package:riodart/features/leaderboard/leaderboard_screen.dart';
import 'package:riodart/features/settings/settings_screen.dart';
import 'package:riodart/features/youtube/youtube_hub_screen.dart';
import 'package:riodart/services/app_state.dart';
import 'package:riodart/services/auth_service.dart';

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
    final hasPopupOpen = state.overlayMode == TimerOverlayMode.card ||
        state.overlayMode == TimerOverlayMode.fullscreen;
    final initials = state.account.name.trim().isNotEmpty
        ? state.account.name.trim()[0].toUpperCase()
        : '';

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
        if (hasPopupOpen) {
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
          preferredSize: const Size.fromHeight(60),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Menu',
                    onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                    icon: Icon(
                      Icons.menu_rounded,
                      size: 24,
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.lightNavy,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => state.setDestination(AppDestination.dashboard),
                    child: const RiodartWordmark(fontSize: 21),
                  ),
                  const Spacer(),
                  InkWell(
                    borderRadius: BorderRadius.circular(99),
                    onTap: () => _showAccountPopup(context, state),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isDark ? AppColors.darkCard : AppColors.lightCard,
                        border: Border.all(
                          color: isDark
                              ? AppColors.darkMint.withAlpha(110)
                              : AppColors.lightTeal.withAlpha(110),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: initials.isNotEmpty
                          ? Text(
                              initials,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: isDark
                                    ? AppColors.darkMint
                                    : AppColors.lightTeal,
                              ),
                            )
                          : Icon(
                              Icons.person_outline_rounded,
                              size: 18,
                              color: isDark
                                  ? AppColors.darkMint
                                  : AppColors.lightNavy,
                            ),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
              ),
            ),
          ),
        ),
        body: Stack(
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 210),
              child: _buildBody(state),
            ),
            // Floating Pill Bottom Navigation
            Positioned(
              left: 16,
              right: 16,
              bottom: 12,
              child: SafeArea(
                top: false,
                child: _FloatingPillNavBar(isDark: isDark),
              ),
            ),
            // Floating Timer Pill & Modal Pomodoro Dialog (rendered above nav pill)
            const FloatingTimerWidget(),
          ],
        ),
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

  void _showAccountPopup(BuildContext context, AppState state) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final card = isDark ? AppColors.darkCard : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final acct = state.account;
    final eval = state.swordEvaluation;
    final dob = acct.dob.isNotEmpty ? acct.dob : state.onboardingBirthDob;

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: border),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SwordBadge(rank: eval.currentRank, size: 46),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            acct.name.isNotEmpty ? acct.name : 'Student Profile',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${eval.currentRank.name} · ${state.studyPlan.displayName}',
                            style: TextStyle(
                              fontSize: 12,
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
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: border),
                  ),
                  child: Row(
                    children: [
                      _AcctStat(state.formattedTotalStudyTime, 'Focused', accent),
                      _VDiv(border),
                      _AcctStat('${state.currentStudyBlockMinutes}m', 'Block', accent),
                      _VDiv(border),
                      _AcctStat('${eval.totalXp}', 'XP', accent),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: border),
                  ),
                  child: Column(
                    children: [
                      _DetailRow(
                        'Email',
                        acct.email.isNotEmpty
                            ? '${acct.email} (${acct.authMethod == 'google' ? 'Google' : 'Email'})'
                            : 'Not signed in',
                      ),
                      _DetailRow('Date of Birth', dob.isNotEmpty ? dob : '—'),
                      _DetailRow(
                        'Class',
                        acct.currentClass.isNotEmpty ? acct.currentClass : '—',
                      ),
                      if (!acct.isOtherClass && acct.board.isNotEmpty)
                        _DetailRow('Board', acct.board),
                      _DetailRow(
                        'Parent\'s Email',
                        acct.parentEmail.isNotEmpty
                            ? acct.parentEmail
                            : 'Required',
                        trailing: IconButton(
                          tooltip: 'Edit parent email',
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: Icon(Icons.edit_outlined, size: 15, color: accent),
                          onPressed: () {
                            Navigator.pop(ctx);
                            _showEditParentEmailDialog(context, state);
                          },
                        ),
                      ),
                      _DetailRow('Daily Goal', '${state.dailyGoalHours} hrs'),
                    ],
                  ),
                ),
                if (state.onboardingExams.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: state.onboardingExams
                        .map((e) => Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(
                                color: accent.withAlpha(22),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                e,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: accent,
                                ),
                              ),
                            ))
                        .toList(),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: border),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          showSwordRanksSheet(context);
                        },
                        child: const Text('Ranks'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: isDark ? AppColors.darkBg : Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () async {
                          Navigator.pop(ctx);
                          if (acct.isSignedIn) {
                            await state.signOut();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Signed out.')),
                              );
                            }
                          } else {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => AuthFlowScreen(
                                  initialMode: AuthEntryMode.login,
                                  dob: dob,
                                  exams: state.onboardingExams,
                                  dailyStudyHours: state.dailyGoalHours,
                                  plan: state.studyPlan,
                                ),
                              ),
                            );
                          }
                        },
                        child: Text(acct.isSignedIn ? 'Sign out' : 'Log in'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Center(
                  child: Text(
                    'Parent\'s email is used for Emergency Stop verification.',
                    style: TextStyle(fontSize: 10.5, color: muted),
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

void _showEditParentEmailDialog(BuildContext context, AppState state) {
  final ctrl = TextEditingController(text: state.account.parentEmail);
  String? error;

  showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setD) => AlertDialog(
        title: const Text('Parent\'s Email'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.coral.withAlpha(20),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.coral.withAlpha(90)),
              ),
              child: const Text(
                'It Will Be Used For Emergency Stop',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: 'Parent\'s email',
                errorText: error,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final em = ctrl.text.trim();
              if (!AuthService.isValidEmail(em)) {
                setD(() => error = 'Enter a valid email address.');
                return;
              }
              await state.updateParentEmail(em);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
}

class _AcctStat extends StatelessWidget {
  final String value;
  final String label;
  final Color accent;

  const _AcctStat(this.value, this.label, this.accent);

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).brightness == Brightness.dark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: accent,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 11, color: muted)),
        ],
      ),
    );
  }
}

class _VDiv extends StatelessWidget {
  final Color color;

  const _VDiv(this.color);

  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 28, color: color);
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Widget? trailing;

  const _DetailRow(this.label, this.value, {this.trailing});

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).brightness == Brightness.dark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 96,
            child: Text(label, style: TextStyle(fontSize: 12, color: muted)),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 6),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class _RiodartMenuDrawer extends StatelessWidget {
  final bool isDark;

  const _RiodartMenuDrawer({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final bg = isDark ? AppColors.darkBg : AppColors.lightBg;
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
                  RiodartLogo(size: 32, showRoundedBox: true),
                  SizedBox(width: 12),
                  RiodartWordmark(fontSize: 20),
                ],
              ),
            ),
            const Divider(height: 1),
            const SizedBox(height: 8),
            SwitchListTile(
              secondary: Icon(
                state.isDarkMode
                    ? Icons.dark_mode_outlined
                    : Icons.light_mode_outlined,
              ),
              title: const Text('Dark Mode',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              value: state.isDarkMode,
              onChanged: (_) => state.toggleTheme(),
            ),
            ListTile(
              leading: const Icon(Icons.military_tech_outlined),
              title: const Text('Sword Ranks & XP',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(
                '${state.swordEvaluation.currentRank.name} · ${state.totalXp} XP',
                style: TextStyle(fontSize: 12, color: muted),
              ),
              onTap: () {
                Navigator.pop(context);
                showSwordRanksSheet(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.school_outlined),
              title: const Text('Study Plan',
                  style: TextStyle(fontWeight: FontWeight.w600)),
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
              title: const Text('Settings & Permissions',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(
                'Usage access, overlay pill, customize widgets',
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
              title: Text(plan.displayName,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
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

    return RefreshIndicator(
      onRefresh: state.refreshPermissionsAndScreenTime,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 152),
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
      ),
    );
  }
}

/// Floating Pill Bottom Navigation Bar
class _FloatingPillNavBar extends StatelessWidget {
  final bool isDark;

  const _FloatingPillNavBar({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final bg = isDark
        ? AppColors.darkSurface.withAlpha(242)
        : AppColors.lightSurface.withAlpha(245);
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final active = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final inactive =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: border, width: 1.1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(isDark ? 125 : 28),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _PillNavItem(
                icon: Icons.dashboard_rounded,
                label: 'Dashboard',
                selected: state.currentDestination == AppDestination.dashboard,
                activeColor: active,
                inactiveColor: inactive,
                onTap: () => state.setDestination(AppDestination.dashboard),
              ),
              _PillNavItem(
                icon: Icons.play_circle_outline_rounded,
                label: 'YouTube',
                selected: state.currentDestination == AppDestination.youtube,
                activeColor: active,
                inactiveColor: inactive,
                onTap: () => state.setDestination(AppDestination.youtube),
              ),
              // Central Play/Pause Button inside Floating Pill
              GestureDetector(
                onTap: state.toggleTimerRunning,
                onLongPress: () =>
                    state.setOverlayMode(TimerOverlayMode.card),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 210),
                  width: state.isTimerRunning ? 44 : 48,
                  height: state.isTimerRunning ? 44 : 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: active,
                  ),
                  child: Icon(
                    state.isTimerRunning
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    size: state.isTimerRunning ? 22 : 26,
                    color: isDark ? AppColors.darkBg : Colors.white,
                  ),
                ),
              ),
              _PillNavItem(
                icon: Icons.bolt_rounded,
                label: 'IDNFLS',
                selected: state.currentDestination == AppDestination.idnfls,
                activeColor: active,
                inactiveColor: inactive,
                onTap: () => state.setDestination(AppDestination.idnfls),
              ),
              _PillNavItem(
                icon: Icons.emoji_events_outlined,
                label: 'Rankings',
                selected:
                    state.currentDestination == AppDestination.leaderboard,
                activeColor: active,
                inactiveColor: inactive,
                onTap: () => state.setDestination(AppDestination.leaderboard),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PillNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final Color activeColor;
  final Color inactiveColor;
  final VoidCallback onTap;

  const _PillNavItem({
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
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 170),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? activeColor.withAlpha(22) : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 1),
            Text(
              label,
              style: TextStyle(
                fontSize: 9.5,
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
