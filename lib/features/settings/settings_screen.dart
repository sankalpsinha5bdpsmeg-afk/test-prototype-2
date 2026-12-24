import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/services/app_state.dart';
import 'package:riodart/services/auth_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final s = state.settings;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 152),
      children: [
        const Text(
          'Settings & Permissions',
          style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 14),

        // Native Android Permissions
        Container(
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 8, 4),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Android Permissions',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Re-check permissions',
                      visualDensity: VisualDensity.compact,
                      onPressed: state.refreshPermissionsAndScreenTime,
                      icon: Icon(
                        Icons.refresh_rounded,
                        size: 18,
                        color: accent,
                      ),
                    ),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.query_stats_rounded),
                title: const Text('Usage Access'),
                subtitle: Text(
                  'Records total screen time & verifies focus streaks',
                  style: TextStyle(fontSize: 11.5, color: muted),
                ),
                trailing: _PermBadge(
                  granted: state.hasUsagePermission,
                  accent: accent,
                ),
                onTap: state.requestUsageAccess,
              ),
              Divider(height: 1, color: border),
              ListTile(
                leading: const Icon(Icons.layers_outlined),
                title: const Text('Display Over Other Apps'),
                subtitle: Text(
                  'Keeps mini Pomodoro pill visible outside RioDart',
                  style: TextStyle(fontSize: 11.5, color: muted),
                ),
                trailing: _PermBadge(
                  granted: state.hasOverlayPermission,
                  accent: accent,
                ),
                onTap: state.requestOverlayAccess,
              ),
              Divider(height: 1, color: border),
              ListTile(
                leading: const Icon(Icons.block_rounded),
                title: const Text('App Blocker (Accessibility)'),
                subtitle: Text(
                  'Blocks selected apps during active focus sessions',
                  style: TextStyle(fontSize: 11.5, color: muted),
                ),
                trailing: _PermBadge(
                  granted: state.hasAccessibilityPermission,
                  accent: accent,
                ),
                onTap: state.requestAccessibilityAccess,
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Appearance & Dashboard Customization
        Container(
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 14, 16, 6),
                child: Text(
                  'Appearance & Widgets',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                ),
              ),
              SwitchListTile(
                title: const Text('Dark Mode'),
                value: state.isDarkMode,
                onChanged: (_) => state.toggleTheme(),
              ),
              SwitchListTile(
                title: const Text('Study Stats & Sword Banner'),
                value: s.showStatsBanner,
                onChanged: (v) =>
                    state.updateSettings(s.copyWith(showStatsBanner: v)),
              ),
              SwitchListTile(
                title: const Text('Weekly Overview & Graph'),
                value: s.showWeeklyOverview,
                onChanged: (v) =>
                    state.updateSettings(s.copyWith(showWeeklyOverview: v)),
              ),
              SwitchListTile(
                title: const Text('Extra Daily Insights'),
                value: s.showExtraInfo,
                onChanged: (v) =>
                    state.updateSettings(s.copyWith(showExtraInfo: v)),
              ),
              SwitchListTile(
                title: const Text('Banner Ad Slot'),
                value: s.showAdSpace,
                onChanged: (v) =>
                    state.updateSettings(s.copyWith(showAdSpace: v)),
              ),
              SwitchListTile(
                title: const Text('Floating Timer Pill'),
                subtitle: Text(
                  'Keep active pill floating in app & across other apps',
                  style: TextStyle(fontSize: 11.5, color: muted),
                ),
                value: s.enableSystemOverlay,
                onChanged: (v) {
                  state.updateSettings(s.copyWith(enableSystemOverlay: v));
                  state.setOverlayMode(
                    v ? TimerOverlayMode.pill : TimerOverlayMode.hidden,
                  );
                },
              ),
              Divider(height: 1, color: border),
              ListTile(
                leading: const Icon(Icons.shield_outlined),
                title: const Text('Parent\'s Email'),
                subtitle: Text(
                  state.account.parentEmail.isNotEmpty
                      ? state.account.parentEmail
                      : 'It Will Be Used For Emergency Stop',
                  style: TextStyle(fontSize: 11.5, color: muted),
                ),
                trailing: const Icon(Icons.edit_outlined, size: 18),
                onTap: () => _showEditParentEmailDialog(context, state),
              ),
              Divider(height: 1, color: border),
              ListTile(
                leading: const Icon(
                  Icons.restart_alt_rounded,
                  color: AppColors.coral,
                ),
                title: const Text(
                  'Reset Study Data to 0',
                  style: TextStyle(
                    color: AppColors.coral,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  'Clears focus time, sessions, goals & saved links',
                  style: TextStyle(fontSize: 11.5, color: muted),
                ),
                onTap: () => _confirmReset(context, state),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showEditParentEmailDialog(BuildContext context, AppState state) {
    showDialog<void>(
      context: context,
      builder: (_) => _EditParentEmailDialog(
        initialEmail: state.account.parentEmail,
        onSave: state.updateParentEmail,
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context, AppState state) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset All Study Data?'),
        content: const Text(
          'This clears your recorded hours, sessions, goals, and saved links back to 0.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.coral),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await state.resetAllProgress();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All study data reset to 0.')),
        );
      }
    }
  }
}

class _EditParentEmailDialog extends StatefulWidget {
  final String initialEmail;
  final Future<void> Function(String email) onSave;

  const _EditParentEmailDialog({
    required this.initialEmail,
    required this.onSave,
  });

  @override
  State<_EditParentEmailDialog> createState() => _EditParentEmailDialogState();
}

class _EditParentEmailDialogState extends State<_EditParentEmailDialog> {
  late final TextEditingController _ctrl;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final em = _ctrl.text.trim();
    if (!AuthService.isValidEmail(em)) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }
    await widget.onSave(em);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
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
            controller: _ctrl,
            autofocus: true,
            keyboardType: TextInputType.emailAddress,
            onSubmitted: (_) => _submit(),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            decoration: InputDecoration(
              labelText: 'Parent\'s email',
              errorText: _error,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _PermBadge extends StatelessWidget {
  final bool granted;
  final Color accent;

  const _PermBadge({required this.granted, required this.accent});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: (granted ? accent : AppColors.amber).withAlpha(24),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        granted ? 'Active' : 'Grant',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: granted ? accent : AppColors.amber,
        ),
      ),
    );
  }
}
