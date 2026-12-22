import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/services/app_state.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final s = state.settings;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.darkSurface : AppColors.lightSurface;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      children: [
        const Text(
          'Settings',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 6),
                child: Text(
                  'Appearance & Dashboard Customization',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
              ),
              SwitchListTile(
                title: const Text('Dark Mode'),
                subtitle: const Text('Switch Riodart theme and adaptive logo'),
                value: state.isDarkMode,
                onChanged: (_) => state.toggleTheme(),
              ),
              SwitchListTile(
                title: const Text('Show Study Statistics Banner'),
                value: s.showStatsBanner,
                onChanged: (v) =>
                    state.updateSettings(s.copyWith(showStatsBanner: v)),
              ),
              SwitchListTile(
                title: const Text('Show Weekly Overview & Graph'),
                value: s.showWeeklyOverview,
                onChanged: (v) =>
                    state.updateSettings(s.copyWith(showWeeklyOverview: v)),
              ),
              SwitchListTile(
                title: const Text('Show Extra Insights (Eye Toggle)'),
                subtitle: const Text('Screen time, leaderboard link & notes'),
                value: s.showExtraInfo,
                onChanged: (v) =>
                    state.updateSettings(s.copyWith(showExtraInfo: v)),
              ),
              SwitchListTile(
                title: const Text('Show Sponsored Banner Space'),
                value: s.showAdSpace,
                onChanged: (v) =>
                    state.updateSettings(s.copyWith(showAdSpace: v)),
              ),
              SwitchListTile(
                title: const Text('Floating Timer Overlay'),
                subtitle: const Text('Keep floating timer pill visible across screens'),
                value: s.enableSystemOverlay,
                onChanged: (v) {
                  state.updateSettings(s.copyWith(enableSystemOverlay: v));
                  state.setOverlayMode(
                    v ? TimerOverlayMode.pill : TimerOverlayMode.hidden,
                  );
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.restart_alt_rounded, color: AppColors.coral),
                title: const Text(
                  'Reset All Data to 0',
                  style: TextStyle(
                    color: AppColors.coral,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: const Text('Clear all study hours, goals, targets & videos'),
                onTap: () async {
                  await state.resetAllProgress();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('All data reset to 0.')),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
