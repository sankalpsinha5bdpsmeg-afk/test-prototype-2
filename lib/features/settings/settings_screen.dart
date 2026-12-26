
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/features/onboarding/screens/onboarding_screen.dart';
import 'package:riodart/models/study_models.dart';
import 'package:riodart/services/app_state.dart';
import 'package:riodart/services/auth_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (lifecycle == AppLifecycleState.resumed && mounted) {
      AppStateScope.of(context).refreshPermissionsAndScreenTime();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _showEditNameDialog(BuildContext context, AppState state) {
    final ctrl = TextEditingController(text: state.account.displayName);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Display Name'),
        content: TextField(
          controller: ctrl,
          maxLength: 24,
          autofocus: true,
          decoration: const InputDecoration(hintText: '2–24 characters'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final err = await state.updateProfilePreferences(
                displayName: ctrl.text,
              );
              if (!ctx.mounted) return;
              if (err != null) {
                ScaffoldMessenger.of(ctx)
                    .showSnackBar(SnackBar(content: Text(err)));
              } else {
                Navigator.of(ctx).pop();
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showParentEmailDialog(BuildContext context, AppState state) {
    final ctrl = TextEditingController(text: state.account.parentEmail);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Parent's Email"),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.emailAddress,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'parent@example.com'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (!AuthService.isValidEmail(ctrl.text)) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('Enter a valid email address.')),
                );
                return;
              }
              await state.updateParentEmail(ctrl.text);
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showAppBlockerSheet(BuildContext context, AppState state) {
    if (state.installedApps.isEmpty) {
      state.loadInstalledApps();
    }
    final searchCtrl = TextEditingController();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          final surface =
              isDark ? AppColors.darkSurface : AppColors.lightSurface;
          final muted = isDark
              ? AppColors.darkTextSecondary
              : AppColors.lightTextSecondary;
          final q = searchCtrl.text.trim().toLowerCase();
          final apps = state.installedApps.where((a) {
            if (q.isEmpty) return true;
            return a.label.toLowerCase().contains(q) ||
                a.packageName.toLowerCase().contains(q);
          }).toList();

          apps.sort((a, b) {
            final aSel =
                state.selectedBlockedPackages.contains(a.packageName) ? 0 : 1;
            final bSel =
                state.selectedBlockedPackages.contains(b.packageName) ? 0 : 1;
            if (aSel != bSel) return aSel.compareTo(bSel);
            return a.label.toLowerCase().compareTo(b.label.toLowerCase());
          });

          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.82,
            maxChildSize: 0.94,
            builder: (_, scrollCtrl) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'App Blocker',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          Text(
                            '${state.selectedBlockedPackages.length} blocked',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.coral,
                            ),
                          ),
                        ],
                      ),
                      if (!state.canEditBlockedApps) ...[
                        const SizedBox(height: 6),
                        const Text(
                          'Locked while a focus session is running.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.coral,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      TextField(
                        controller: searchCtrl,
                        onChanged: (_) => setSheetState(() {}),
                        decoration: const InputDecoration(
                          hintText: 'Search apps...',
                          prefixIcon: Icon(Icons.search_rounded),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: state.isLoadingApps
                      ? const Center(child: CircularProgressIndicator())
                      : ListView.builder(
                          controller: scrollCtrl,
                          padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
                          itemCount: apps.length,
                          itemBuilder: (_, i) {
                            final app = apps[i];
                            final blocked = state.selectedBlockedPackages
                                .contains(app.packageName);
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                color: blocked
                                    ? AppColors.coral
                                        .withAlpha(isDark ? 36 : 20)
                                    : surface,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: SwitchListTile(
                                value: blocked,
                                activeColor: AppColors.coral,
                                onChanged: state.canEditBlockedApps
                                    ? (_) async {
                                        HapticFeedback.selectionClick();
                                        await state.toggleBlockedPackage(
                                            app.packageName);
                                        setSheetState(() {});
                                      }
                                    : null,
                                title: Text(
                                  app.label,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14.5,
                                  ),
                                ),
                                subtitle: Text(
                                  app.packageName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 11, color: muted),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _confirmDeleteAccount(BuildContext context, AppState state) {
    bool deleting = false;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text(
            'Are You Sure You Want To Delete Your account',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
          ),
          content: const Text(
            'This permanently removes your account, leaderboard entry, focus history, and local app data.',
            style: TextStyle(fontSize: 13.5, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: deleting ? null : () => Navigator.of(ctx).pop(),
              child: const Text('No'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.coral,
                foregroundColor: Colors.white,
              ),
              onPressed: deleting
                  ? null
                  : () async {
                      setDialogState(() => deleting = true);
                      await state.deleteCurrentAccount();
                      if (!ctx.mounted) return;
                      Navigator.of(ctx).pushAndRemoveUntil(
                        MaterialPageRoute<void>(
                          builder: (_) => const OnboardingScreen(),
                        ),
                        (_) => false,
                      );
                    },
              child: deleting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Yes'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _permissionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool granted,
    required Color accent,
    required Color muted,
    required VoidCallback onGrant,
  }) {
    return ListTile(
      leading: Icon(
        granted ? Icons.check_circle_rounded : icon,
        color: granted ? accent : AppColors.amber,
      ),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(fontSize: 12, color: muted),
      ),
      trailing: granted
          ? Text(
              'Ready',
              style: TextStyle(
                color: accent,
                fontWeight: FontWeight.w800,
                fontSize: 12.5,
              ),
            )
          : FilledButton(
              onPressed: onGrant,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              child: const Text('Grant', style: TextStyle(fontSize: 12.5)),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final s = state.settings;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 152),
        children: [
          const Text(
            'Settings',
            style: TextStyle(
              fontSize: 31,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.9,
            ),
          ),
          const SizedBox(height: 16),

          // Profile & Account
          _SectionHeader(title: 'Account', muted: muted),
          Container(
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.person_outline_rounded, color: accent),
                  title: const Text(
                    'Display Name',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    state.account.displayName.isNotEmpty
                        ? state.account.displayName
                        : 'Scholar',
                    style: TextStyle(color: muted),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _showEditNameDialog(context, state),
                ),
                if (state.account.email.isNotEmpty)
                  ListTile(
                    leading: Icon(Icons.email_outlined, color: accent),
                    title: const Text(
                      'Signed-in Email',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      state.account.email,
                      style: TextStyle(color: muted),
                    ),
                  ),
                ListTile(
                  leading: Icon(Icons.shield_outlined, color: accent),
                  title: const Text(
                    "Parent's Email",
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    state.account.parentEmail.isNotEmpty
                        ? state.account.parentEmail
                        : 'Not set (used for Emergency Stop)',
                    style: TextStyle(color: muted),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _showParentEmailDialog(context, state),
                ),
                SwitchListTile(
                  value: state.account.showOnLeaderboard,
                  activeColor: accent,
                  title: const Text(
                    'Show on Daily Rankings',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                  ),
                  subtitle: Text(
                    'Appear on the daily focus leaderboard',
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                  onChanged: (v) {
                    HapticFeedback.selectionClick();
                    state.updateProfilePreferences(showOnLeaderboard: v);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Permissions
          _SectionHeader(title: 'Permissions', muted: muted),
          Container(
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                _permissionTile(
                  icon: Icons.insights_rounded,
                  title: 'Usage Access',
                  subtitle: 'Tracks daily screen time vs. focus curves',
                  granted: state.hasUsagePermission,
                  accent: accent,
                  muted: muted,
                  onGrant: state.requestUsageAccess,
                ),
                _permissionTile(
                  icon: Icons.picture_in_picture_alt_rounded,
                  title: 'Display Over Other Apps',
                  subtitle: 'Shows the floating timer over other apps',
                  granted: state.hasOverlayPermission,
                  accent: accent,
                  muted: muted,
                  onGrant: state.requestOverlayAccess,
                ),
                _permissionTile(
                  icon: Icons.accessibility_new_rounded,
                  title: 'Accessibility Blocker',
                  subtitle: 'Locks distracting apps during focus blocks',
                  granted: state.hasAccessibilityPermission,
                  accent: accent,
                  muted: muted,
                  onGrant: state.requestAccessibilityAccess,
                ),
                _permissionTile(
                  icon: Icons.notifications_active_rounded,
                  title: 'Notifications',
                  subtitle: 'Break alerts, focus pings & daily sword progress',
                  granted: state.hasNotificationPermission,
                  accent: accent,
                  muted: muted,
                  onGrant: state.requestNotificationAccess,
                ),
                _permissionTile(
                  icon: Icons.alarm_rounded,
                  title: 'Alarms & Reminders',
                  subtitle: 'Exact phase transition alerts while screen is off',
                  granted: state.hasExactAlarmPermission,
                  accent: accent,
                  muted: muted,
                  onGrant: state.requestExactAlarmAccess,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Focus Plan & Journey
          _SectionHeader(title: 'Focus Plan & Journey', muted: muted),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  state.journeyProgressHeadline,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 10),
                ...StudyPlanType.values.map((plan) {
                  final sel = state.studyPlan == plan;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: sel
                          ? accent.withAlpha(isDark ? 34 : 22)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: sel
                            ? accent.withAlpha(110)
                            : muted.withAlpha(45),
                      ),
                    ),
                    child: ListTile(
                      dense: true,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        state.setStudyPlan(plan);
                      },
                      title: Text(
                        plan.displayName,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: sel ? accent : null,
                        ),
                      ),
                      subtitle: Text(
                        plan.subtitle,
                        style: TextStyle(fontSize: 11.5, color: muted),
                      ),
                      trailing: Icon(
                        sel
                            ? Icons.check_circle_rounded
                            : Icons.circle_outlined,
                        color: sel ? accent : muted.withAlpha(120),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Text(
                      'Daily Focus Goal',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const Spacer(),
                    Text(
                      '${state.dailyGoalHours}h / day',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: accent,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: state.dailyGoalHours.toDouble(),
                  min: 1,
                  max: 24,
                  divisions: 23,
                  activeColor: accent,
                  label: '${state.dailyGoalHours}h',
                  onChanged: (v) => state.setDailyGoalHours(v.round()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // App Blocker & Dashboard Toggles
          _SectionHeader(title: 'Blocker & Dashboard', muted: muted),
          Container(
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.shield_rounded,
                      color: AppColors.coral),
                  title: const Text(
                    'App Blocker',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${state.selectedBlockedPackages.length} distracting apps blocked during focus',
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _showAppBlockerSheet(context, state),
                ),
                SwitchListTile(
                  value: s.enableSystemOverlay,
                  activeColor: accent,
                  title: const Text(
                    'Floating System Timer',
                    style:
                        TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                  ),
                  subtitle: Text(
                    'Show countdown pill over other apps',
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                  onChanged: (v) {
                    HapticFeedback.selectionClick();
                    state.updateSettings(DashboardSettings(
                      showStatsBanner: s.showStatsBanner,
                      showWeeklyOverview: s.showWeeklyOverview,
                      showExtraInfo: s.showExtraInfo,
                      enableSystemOverlay: v,
                    ));
                  },
                ),
                SwitchListTile(
                  value: s.showWeeklyOverview,
                  activeColor: accent,
                  title: const Text(
                    'Weekly Rhythm Card',
                    style:
                        TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                  ),
                  onChanged: (v) {
                    HapticFeedback.selectionClick();
                    state.updateSettings(DashboardSettings(
                      showStatsBanner: s.showStatsBanner,
                      showWeeklyOverview: v,
                      showExtraInfo: s.showExtraInfo,
                      enableSystemOverlay: s.enableSystemOverlay,
                    ));
                  },
                ),
                SwitchListTile(
                  value: s.showStatsBanner,
                  activeColor: accent,
                  title: const Text(
                    'Stats Summary Row',
                    style:
                        TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                  ),
                  onChanged: (v) {
                    HapticFeedback.selectionClick();
                    state.updateSettings(DashboardSettings(
                      showStatsBanner: v,
                      showWeeklyOverview: s.showWeeklyOverview,
                      showExtraInfo: s.showExtraInfo,
                      enableSystemOverlay: s.enableSystemOverlay,
                    ));
                  },
                ),
                SwitchListTile(
                  value: s.showExtraInfo,
                  activeColor: accent,
                  title: const Text(
                    '14-Day Chart & Top Scholars',
                    style:
                        TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                  ),
                  onChanged: (v) {
                    HapticFeedback.selectionClick();
                    state.updateSettings(DashboardSettings(
                      showStatsBanner: s.showStatsBanner,
                      showWeeklyOverview: s.showWeeklyOverview,
                      showExtraInfo: v,
                      enableSystemOverlay: s.enableSystemOverlay,
                    ));
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Appearance
          _SectionHeader(title: 'Appearance', muted: muted),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(18),
            ),
            child: SegmentedButton<AppThemePreference>(
              segments: const [
                ButtonSegment(
                  value: AppThemePreference.system,
                  label: Text('System'),
                ),
                ButtonSegment(
                  value: AppThemePreference.light,
                  label: Text('Light'),
                ),
                ButtonSegment(
                  value: AppThemePreference.dark,
                  label: Text('Dark'),
                ),
              ],
              selected: {state.themePreference},
              onSelectionChanged: (sel) {
                HapticFeedback.selectionClick();
                state.setThemePreference(sel.first);
              },
            ),
          ),
          const SizedBox(height: 18),

          // Session & Danger Zone
          Container(
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.logout_rounded, color: muted),
                  title: const Text(
                    'Sign Out',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  onTap: () async {
                    await state.signOut();
                    if (!context.mounted) return;
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute<void>(
                        builder: (_) => const OnboardingScreen(),
                      ),
                      (_) => false,
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.delete_forever_rounded,
                      color: AppColors.coral),
                  title: const Text(
                    'Delete Account',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.coral,
                    ),
                  ),
                  onTap: () => _confirmDeleteAccount(context, state),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final Color muted;

  const _SectionHeader({required this.title, required this.muted});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.4,
          color: muted,
        ),
      ),
    );
  }
}
