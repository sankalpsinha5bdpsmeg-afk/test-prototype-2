import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/features/onboarding/screens/onboarding_screen.dart';
import 'package:riodart/models/study_models.dart';
import 'package:riodart/services/app_state.dart';
import 'package:riodart/services/auth_service.dart';
import 'package:riodart/widgets/ad_widgets.dart';
import 'package:riodart/widgets/riodart_logo.dart';
import 'package:riodart/widgets/sword_emblem.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  // Signature iOS 26 dark-squircle icon tint tones matching the reference screenshot
  static const Color _iconSilver = Color(0xFFD2D6DC);
  static const Color _iconBlue = Color(0xFF4CA8FF);
  static const Color _iconGreen = Color(0xFF3FD175);
  static const Color _iconRed = Color(0xFFFF4D5A);
  static const Color _iconAmber = Color(0xFFF6B94C);

  void _editDisplayName(BuildContext context, AppState state) {
    final ctrl = TextEditingController(text: state.account.displayName);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update Display Name'),
        content: TextField(
          controller: ctrl,
          maxLength: 24,
          textCapitalization: TextCapitalization.words,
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

  void _showPomodoroLevelSheet(BuildContext context, AppState state) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? AppColors.darkBg : const Color(0xFFF2F2F7);
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
    final divider = isDark ? AppColors.darkDivider : const Color(0xFFE6E6EA);
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final muted =
        isDark ? AppColors.darkTextSecondary : const Color(0xFF7B7B80);

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: sheetBg,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  'Pomodoro Level',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 5, 8, 16),
                child: Text(
                  state.hasSessionInProgress
                      ? 'Current session stays locked at ${state.formatDurationCompact(state.totalSessionPlannedSeconds)} total. Your chosen level applies to the next session.'
                      : 'Choose your default focus and break cadence anytime.',
                  style: TextStyle(fontSize: 13, color: muted, height: 1.35),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(24),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: List.generate(StudyPlanType.values.length, (i) {
                    final plan = StudyPlanType.values[i];
                    final selected = state.studyPlan == plan;
                    final studyM = state.studyMinutesForPlan(plan);
                    final breakM = state.breakMinutesForPlan(plan);
                    final totalM = state.totalMinutesForPlan(
                      plan,
                      state.selectedBlockCount,
                    );
                    final iconData = switch (plan) {
                      StudyPlanType.focusBuilder => Icons.spa_outlined,
                      StudyPlanType.focusDeveloper =>
                        Icons.trending_up_rounded,
                      StudyPlanType.focusAchiever =>
                        Icons.local_fire_department_outlined,
                    };
                    final iconColor = switch (plan) {
                      StudyPlanType.focusBuilder => _iconGreen,
                      StudyPlanType.focusDeveloper => _iconBlue,
                      StudyPlanType.focusAchiever => _iconRed,
                    };

                    return Column(
                      children: [
                        InkWell(
                          onTap: () async {
                            HapticFeedback.selectionClick();
                            final appliedNow = await state.setStudyPlan(plan);
                            if (!ctx.mounted) return;
                            Navigator.of(ctx).pop();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    appliedNow
                                        ? '${plan.displayName} active (${totalM}m total for ${state.selectedBlockCount}×).'
                                        : '${plan.displayName} saved for your next session.',
                                  ),
                                ),
                              );
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                _DarkSquircleIcon(
                                  icon: iconData,
                                  tint: iconColor,
                                  isDark: isDark,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        plan.displayName,
                                        style: const TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${studyM}m focus / ${breakM}m break · ${totalM}m total (${state.selectedBlockCount}×)',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (selected)
                                  Icon(
                                    Icons.check_rounded,
                                    color: accent,
                                    size: 21,
                                  ),
                              ],
                            ),
                          ),
                        ),
                        if (i < StudyPlanType.values.length - 1)
                          Divider(
                            height: 0.5,
                            thickness: 0.5,
                            indent: 60,
                            color: divider,
                          ),
                      ],
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSessionLengthSheet(BuildContext context, AppState state) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? AppColors.darkBg : const Color(0xFFF2F2F7);
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
    final divider = isDark ? AppColors.darkDivider : const Color(0xFFE6E6EA);
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final muted =
        isDark ? AppColors.darkTextSecondary : const Color(0xFF7B7B80);
    final presets = state.pomodoroPresets;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: sheetBg,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  'Session Length',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 5, 8, 16),
                child: Text(
                  state.hasSessionInProgress
                      ? 'Current session keeps its locked total time. New length applies next session.'
                      : 'Based on ${state.studyPlan.displayName}. Breaks are excluded from focus stats.',
                  style: TextStyle(fontSize: 13, color: muted, height: 1.35),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(24),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: List.generate(presets.length, (i) {
                    final p = presets[i];
                    final selected = state.selectedBlockCount == p.blockCount;
                    return Column(
                      children: [
                        InkWell(
                          onTap: () async {
                            HapticFeedback.selectionClick();
                            final appliedNow = await state
                                .selectPomodoroBlockCount(p.blockCount);
                            if (!ctx.mounted) return;
                            Navigator.of(ctx).pop();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    appliedNow
                                        ? 'Session set to ${p.blockCount}× · ${p.totalMinutes}m total (${p.focusOnlyMinutes}m focus).'
                                        : 'Saved ${p.blockCount}× for your next session.',
                                  ),
                                ),
                              );
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                _DarkSquircleIcon(
                                  icon: Icons.layers_outlined,
                                  tint: _iconSilver,
                                  isDark: isDark,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${p.blockCount} ${p.blockCount == 1 ? 'Block' : 'Blocks'} · ${p.totalMinutes}m Total',
                                        style: const TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${p.formulaLabel} (${p.focusOnlyMinutes}m focus counted)',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (selected)
                                  Icon(
                                    Icons.check_rounded,
                                    color: accent,
                                    size: 21,
                                  ),
                              ],
                            ),
                          ),
                        ),
                        if (i < presets.length - 1)
                          Divider(
                            height: 0.5,
                            thickness: 0.5,
                            indent: 60,
                            color: divider,
                          ),
                      ],
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDailyGoalSheet(BuildContext context, AppState state) {
    int selected = state.dailyGoalHours;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? AppColors.darkBg : const Color(0xFFF2F2F7);
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: sheetBg,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Daily Focus Goal',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 14),
                Center(
                  child: Text(
                    '$selected ${selected == 1 ? 'hour' : 'hours'} / day',
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: accent,
                      letterSpacing: -0.8,
                    ),
                  ),
                ),
                Slider(
                  value: selected.toDouble(),
                  min: 1,
                  max: 24,
                  divisions: 23,
                  onChanged: (v) => setModalState(() => selected = v.round()),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [1, 2, 3, 4, 6, 8].map((h) {
                    return ChoiceChip(
                      label: Text('${h}h'),
                      selected: selected == h,
                      onSelected: (_) => setModalState(() => selected = h),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () async {
                    await state.setDailyGoalHours(selected);
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                  child: const Text('Save Goal'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showAppearanceSheet(BuildContext context, AppState state) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => AnimatedBuilder(
        animation: state,
        builder: (ctx, _) {
          final isDark = state.themePreference == AppThemePreference.dark ||
              (state.themePreference == AppThemePreference.system &&
                  MediaQuery.platformBrightnessOf(ctx) == Brightness.dark);
          final trackBg =
              isDark ? AppColors.darkSurfaceAlt : const Color(0xFFE5E5EA);
          final thumbBg =
              isDark ? AppColors.darkSurfaceElevated : Colors.white;
          final muted =
              isDark ? AppColors.darkTextSecondary : const Color(0xFF7B7B80);

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 26),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Appearance & App Icon',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Follows your device mode by default. The home screen icon swaps when leaving Riodart.',
                    style: TextStyle(fontSize: 13, color: muted, height: 1.35),
                  ),
                  const SizedBox(height: 18),
                  CupertinoSlidingSegmentedControl<AppThemePreference>(
                    groupValue: state.themePreference,
                    backgroundColor: trackBg,
                    thumbColor: thumbBg,
                    onValueChanged: (pref) {
                      if (pref != null) {
                        HapticFeedback.selectionClick();
                        state.setThemePreference(pref);
                      }
                    },
                    children: const {
                      AppThemePreference.system: Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'System',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      AppThemePreference.dark: Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'Dark',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      AppThemePreference.light: Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'Light',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _confirmSignOut(BuildContext context, AppState state) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out of Riodart?'),
        content: const Text(
          'Your local data stays isolated to this account ID and won’t be visible to another account.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.coral,
              foregroundColor: Colors.white,
            ),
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

  void _confirmResetProgress(BuildContext context, AppState state) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset local progress?'),
        content: const Text(
          'Clears local focus logs, tasks, and saved lectures on this device. Already synced Supabase sessions remain on the server.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.coral,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              await state.resetAllProgress();
              if (!ctx.mounted) return;
              Navigator.of(ctx).pop();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Local progress cleared.')),
                );
              }
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // Matches the airy iOS 26 neutral backdrop behind pure white rounded cards
    final pageBg = isDark ? AppColors.darkBg : const Color(0xFFF2F2F7);
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
    final muted =
        isDark ? AppColors.darkTextSecondary : const Color(0xFF6B6B70);
    final s = state.settings;
    final eval = state.swordEvaluation;
    final displayName = state.account.displayName.isNotEmpty
        ? state.account.displayName
        : 'Scholar';
    final themeLabel = switch (state.themePreference) {
      AppThemePreference.system => 'System',
      AppThemePreference.dark => 'Dark',
      AppThemePreference.light => 'Light',
    };

    return ColoredBox(
      color: pageBg,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 152),
          children: [
            // Top floating circular back button (mirrors reference screenshot)
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: cardBg,
                  shape: BoxShape.circle,
                  boxShadow: isDark
                      ? null
                      : [
                          BoxShadow(
                            color: Colors.black.withAlpha(14),
                            blurRadius: 12,
                            offset: const Offset(0, 3),
                          ),
                        ],
                ),
                child: IconButton(
                  tooltip: 'Back to Home',
                  padding: EdgeInsets.zero,
                  icon: Icon(
                    Icons.chevron_left_rounded,
                    size: 28,
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : const Color(0xFF1C1C1E),
                  ),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    state.setDestination(AppDestination.dashboard);
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Centered Hero Intro Card (mirrors the "General" top card in the screenshot)
            Container(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(28),
                boxShadow: isDark
                    ? null
                    : [
                        BoxShadow(
                          color: Colors.black.withAlpha(8),
                          blurRadius: 18,
                          offset: const Offset(0, 4),
                        ),
                      ],
              ),
              child: Column(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isDark
                            ? const [Color(0xFF232F38), Color(0xFF141C22)]
                            : const [Color(0xFF2C3138), Color(0xFF14171C)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Center(
                      child: RiodartLogo(size: 38, forceDark: true),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Settings',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Manage your overall setup and preferences for Riodart, such as Pomodoro levels, focus goals, privacy, and app permissions.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.38,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : const Color(0xFF3A3A3C),
                    ),
                  ),
