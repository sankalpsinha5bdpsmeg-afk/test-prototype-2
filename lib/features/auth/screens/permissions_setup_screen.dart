import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/features/shell/main_shell.dart';
import 'package:riodart/services/app_state.dart';
import 'package:riodart/widgets/riodart_logo.dart';

class PermissionsSetupScreen extends StatefulWidget {
  const PermissionsSetupScreen({super.key});

  @override
  State<PermissionsSetupScreen> createState() => _PermissionsSetupScreenState();
}

class _PermissionsSetupScreenState extends State<PermissionsSetupScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        AppStateScope.of(context).refreshPermissionsAndScreenTime();
      }
    });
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

  Future<void> _continue() async {
    final state = AppStateScope.of(context);
    await state.markExistingLoginReady();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const MainShell()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final firstName = state.account.displayName.isNotEmpty
        ? state.account.displayName
        : 'back';

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const RiodartLogo(size: 32),
                  const SizedBox(width: 10),
                  const Text(
                    'Riodart',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 26),
              Text(
                'Welcome $firstName',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.7,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Your account details are already restored. Just enable the permissions below for tracking, exact alarms, alerts, and app locking.',
                style: TextStyle(fontSize: 14.5, color: muted, height: 1.4),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: ListView(
                  children: [
                    _PermissionRow(
                      surface: surface,
                      accent: accent,
                      muted: muted,
                      isDark: isDark,
                      icon: Icons.insights_rounded,
                      title: 'Usage Access',
                      subtitle:
                          'Records full daily screen time vs. focus curves.',
                      granted: state.hasUsagePermission,
                      onGrant: state.requestUsageAccess,
                    ),
                    _PermissionRow(
                      surface: surface,
                      accent: accent,
                      muted: muted,
                      isDark: isDark,
                      icon: Icons.picture_in_picture_alt_rounded,
                      title: 'Display Over Other Apps',
                      subtitle: 'Shows the floating timer popup above apps.',
                      granted: state.hasOverlayPermission,
                      onGrant: state.requestOverlayAccess,
                    ),
                    _PermissionRow(
                      surface: surface,
                      accent: accent,
                      muted: muted,
                      isDark: isDark,
                      icon: Icons.accessibility_new_rounded,
                      title: 'Accessibility Blocker',
                      subtitle:
                          'Locks your selected distracting apps during focus.',
                      granted: state.hasAccessibilityPermission,
                      onGrant: state.requestAccessibilityAccess,
                    ),
                    _PermissionRow(
                      surface: surface,
                      accent: accent,
                      muted: muted,
                      isDark: isDark,
                      icon: Icons.notifications_active_rounded,
                      title: 'Notifications',
                      subtitle:
                          'Break start alerts, back-to-focus pings & daily sword updates.',
                      granted: state.hasNotificationPermission,
                      onGrant: state.requestNotificationAccess,
                    ),
                    _PermissionRow(
                      surface: surface,
                      accent: accent,
                      muted: muted,
                      isDark: isDark,
                      icon: Icons.alarm_rounded,
                      title: 'Alarms & Reminders',
                      subtitle:
                          'Fires exact break, back-to-focus & completion alerts while locked.',
                      granted: state.hasExactAlarmPermission,
                      onGrant: state.requestExactAlarmAccess,
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        'Android 13+ tip: If Accessibility appears greyed out ("Restricted setting"), open Settings → Apps → Riodart → ⋮ → Allow restricted settings.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: muted,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _continue,
                child: const Text('Continue to Riodart'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  final Color surface;
  final Color accent;
  final Color muted;
  final bool isDark;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool granted;
  final VoidCallback onGrant;

  const _PermissionRow({
    required this.surface,
    required this.accent,
    required this.muted,
    required this.isDark,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.onGrant,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: granted ? accent.withAlpha(isDark ? 28 : 20) : surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: (granted ? accent : AppColors.amber).withAlpha(32),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              granted ? Icons.check_rounded : icon,
              color: granted ? accent : AppColors.amber,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(fontSize: 12, color: muted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (granted)
            Text(
              'Ready',
              style: TextStyle(
                color: accent,
                fontWeight: FontWeight.w800,
                fontSize: 12.5,
              ),
            )
          else
            FilledButton(
              onPressed: onGrant,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              child: const Text('Grant', style: TextStyle(fontSize: 13)),
            ),
        ],
      ),
    );
  }
}
