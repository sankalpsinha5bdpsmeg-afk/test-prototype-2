import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/features/onboarding/screens/onboarding_screen.dart';
import 'package:riodart/models/study_models.dart';
import 'package:riodart/services/app_state.dart';
import 'package:riodart/services/auth_service.dart';
import 'package:riodart/widgets/sword_emblem.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _editDisplayName(BuildContext context, AppState state) {
    final ctrl = TextEditingController(text: state.account.displayName);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update Display Name'),
        content: TextField(
          controller: ctrl,
          maxLength: 24,
          decoration: const InputDecoration(
            labelText: 'Display name (2–24 chars)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final err = await state.updateProfilePreferences(
                displayName: ctrl.text.trim(),
              );
              if (!ctx.mounted) return;
              Navigator.of(ctx).pop();
              if (err != null && context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(err)));
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _editParentEmail(BuildContext context, AppState state) {
    final ctrl = TextEditingController(text: state.account.parentEmail);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Parent's Email"),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'It Will Be Used For Emergency Stop',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (!AuthService.isValidEmail(ctrl.text)) {
                ScaffoldMessenger.of(context).showSnackBar(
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

  void _confirmSignOut(BuildContext context, AppState state) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out of RioDart?'),
        content: const Text(
          'Your local data stays isolated to this account ID and won’t be visible to another account.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.coral),
            onPressed: () async {
              await state.signOut();
              if (!context.mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      const OnboardingScreen(isAlreadyAuthenticated: false),
                ),
                (_) => false,
              );
            },
            child: const Text('Log Out'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final s = state.settings;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 140),
        children: [
          const Text(
            'Settings',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 14),

          // Profile Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  SwordEmblem(rank: state.swordEvaluation.currentRank, size: 52),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          state.account.displayName.isNotEmpty
                              ? state.account.displayName
                              : 'Scholar',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          state.account.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: muted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => _editDisplayName(context, state),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Theme & Dynamic Launcher Icon
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Appearance & App Icon',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Follows your device mode by default. Home screen icon swaps automatically when leaving the app.',
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: AppThemePreference.values.map((pref) {
                      final label = switch (pref) {
                        AppThemePreference.system => 'System',
                        AppThemePreference.dark => 'Dark',
                        AppThemePreference.light => 'Light',
                      };
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: ChoiceChip(
                            label: Center(child: Text(label)),
                            selected: state.themePreference == pref,
                            onSelected: (_) => state.setThemePreference(pref),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Privacy & Accountability
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  value: state.account.showOnLeaderboard,
                  onChanged: (v) async {
                    final err = await state.updateProfilePreferences(
                      showOnLeaderboard: v,
                    );
                    if (err != null && context.mounted) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text(err)));
                    }
                  },
                  title: const Text(
                    'Show on Leaderboard',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Visible to other scholars in Rankings.',
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.shield_outlined),
                  title: const Text(
                    "Parent's Email (Emergency Stop)",
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    state.account.parentEmail.isNotEmpty
                        ? state.account.parentEmail
                        : 'Not set',
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                  trailing: const Icon(Icons.edit_outlined, size: 18),
                  onTap: () => _editParentEmail(context, state),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Dashboard layout (No banner ad toggle — sponsored slot is permanent)
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  value: s.showStatsBanner,
                  onChanged: (v) =>
                      state.updateSettings(s.copyWith(showStatsBanner: v)),
                  title: const Text(
                    'Stats Summary Cards',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  value: s.showWeeklyOverview,
                  onChanged: (v) =>
                      state.updateSettings(s.copyWith(showWeeklyOverview: v)),
                  title: const Text(
                    'Weekly Rhythm Rings',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  value: s.showExtraInfo,
                  onChanged: (v) =>
                      state.updateSettings(s.copyWith(showExtraInfo: v)),
                  title: const Text(
                    'Analytics Curve & Rankings Preview',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  value: s.enableSystemOverlay,
                  onChanged: (v) =>
                      state.updateSettings(s.copyWith(enableSystemOverlay: v)),
                  title: const Text(
                    'Floating System Timer Pill',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Android Permissions & Sync
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.insights_rounded),
                  title: const Text('Usage Access'),
                  subtitle: Text(
                    state.hasUsagePermission ? 'Granted' : 'Not granted',
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: state.requestUsageAccess,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.picture_in_picture_alt_rounded),
                  title: const Text('Display Over Other Apps'),
                  subtitle: Text(
                    state.hasOverlayPermission ? 'Granted' : 'Not granted',
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: state.requestOverlayAccess,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.accessibility_new_rounded),
                  title: const Text('Accessibility Blocker'),
                  subtitle: Text(
                    state.hasAccessibilityPermission ? 'Active' : 'Inactive',
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: state.requestAccessibilityAccess,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.cloud_upload_outlined),
                  title: const Text('Sync Focus Sessions Now'),
                  subtitle: Text(
                    '${state.formatDurationCompact(state.unsyncedFocusSeconds)} pending upload',
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                  onTap: () async {
                    await state.syncPendingSessions();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Sync attempt finished.')),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          OutlinedButton.icon(
            onPressed: () => _confirmSignOut(context, state),
            icon: const Icon(Icons.logout_rounded, color: AppColors.coral),
            label: const Text(
              'Log Out',
              style: TextStyle(color: AppColors.coral),
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () async {
              await state.resetAllProgress();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Local progress cleared.')),
                );
              }
            },
            child: Text(
              'Reset Local Study Progress',
              style: TextStyle(color: muted, fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }
}
