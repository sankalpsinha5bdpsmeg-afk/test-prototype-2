import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/features/onboarding/screens/onboarding_screen.dart';
import 'package:riodart/features/settings/app_blocker_screen.dart';
import 'package:riodart/models/study_models.dart';
import 'package:riodart/services/app_state.dart';
import 'package:riodart/services/auth_service.dart';
import 'package:riodart/widgets/ad_widgets.dart';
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
              final savedRemote = await state.updateParentEmail(ctrl.text);
              if (!ctx.mounted) return;
              Navigator.of(ctx).pop();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      savedRemote
                          ? 'Parent email saved to your account.'
                          : 'Saved locally — will sync to your account when online.',
                    ),
                  ),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showPomodoroLevelSheet(BuildContext context, AppState state) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final groupBg = isDark ? AppColors.darkSurfaceAlt : AppColors.lightSurface;
    final divider = isDark ? AppColors.darkDivider : AppColors.lightDivider;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightBg,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  'Focus Journey & Plan',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 4, 6, 14),
                child: Text(
                  state.hasSessionInProgress
                      ? 'Active session keeps its total time (${state.formatDurationCompact(state.totalSessionPlannedSeconds)}). ${state.journeyStudyDays} study days logged · choices save to your account.'
                      : '${state.journeyStudyDays} study days logged · ${state.journeyProgressHeadline}. Missed days don’t reset progress, and any choice here is saved.',
                  style: TextStyle(fontSize: 12.5, color: muted, height: 1.35),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: groupBg,
                  borderRadius: BorderRadius.circular(16),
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
                    final badgeColor = switch (plan) {
                      StudyPlanType.focusBuilder => const Color(0xFF34C759),
                      StudyPlanType.focusDeveloper => const Color(0xFF0A84FF),
                      StudyPlanType.focusAchiever => const Color(0xFFFF6B4A),
                      StudyPlanType.commonGround => const Color(0xFFE0A43E),
                    };
                    final badgeIcon = switch (plan) {
                      StudyPlanType.focusBuilder => Icons.spa_rounded,
                      StudyPlanType.focusDeveloper => Icons.trending_up_rounded,
                      StudyPlanType.focusAchiever =>
                        Icons.local_fire_department_rounded,
                      StudyPlanType.commonGround => Icons.emoji_events_rounded,
                    };
                    final milestoneLabel = switch (plan) {
                      StudyPlanType.focusBuilder => 'Start',
                      StudyPlanType.focusDeveloper => 'Day 14',
                      StudyPlanType.focusAchiever => 'Day 35',
                      StudyPlanType.commonGround => 'Day 60',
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
                                        ? '${plan.displayName} active (${totalM}m total for ${state.selectedBlockCount}×) & saved.'
                                        : '${plan.displayName} saved — active session keeps its current total time.',
                                  ),
                                ),
                              );
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 13,
                            ),
                            child: Row(
                              children: [
                                _IosIconBadge(
                                  icon: badgeIcon,
                                  color: badgeColor,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              plan.displayName,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 15.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: badgeColor.withAlpha(32),
                                              borderRadius:
                                                  BorderRadius.circular(99),
                                            ),
                                            child: Text(
                                              milestoneLabel,
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w800,
                                                color: badgeColor,
                                              ),
                                            ),
                                          ),
                                        ],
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
                                    size: 22,
                                  ),
                              ],
                            ),
                          ),
                        ),
                        if (i < StudyPlanType.values.length - 1)
                          Divider(
                            height: 0.5,
                            thickness: 0.5,
                            indent: 56,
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
    final groupBg = isDark ? AppColors.darkSurfaceAlt : AppColors.lightSurface;
    final divider = isDark ? AppColors.darkDivider : AppColors.lightDivider;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final presets = state.pomodoroPresets;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightBg,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  'Default Session Length',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 4, 6, 14),
                child: Text(
                  state.hasSessionInProgress
                      ? 'Current session keeps its locked total time. New length applies next session.'
                      : 'Based on ${state.studyPlan.displayName}. Breaks are excluded from focus stats.',
                  style: TextStyle(fontSize: 12.5, color: muted, height: 1.35),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: groupBg,
                  borderRadius: BorderRadius.circular(16),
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
                              horizontal: 14,
                              vertical: 13,
                            ),
                            child: Row(
                              children: [
                                const _IosIconBadge(
                                  icon: Icons.layers_rounded,
                                  color: Color(0xFF1F9D88),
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
                                          fontWeight: FontWeight.w700,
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
                                    size: 22,
                                  ),
                              ],
                            ),
                          ),
                        ),
                        if (i < presets.length - 1)
                          Divider(
                            height: 0.5,
                            thickness: 0.5,
                            indent: 56,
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
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightBg,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Daily Focus Goal',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    '$selected ${selected == 1 ? 'hour' : 'hours'} / day',
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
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
                const SizedBox(height: 16),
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

  void _confirmDeleteAccount(BuildContext context, AppState state) {
    bool deleting = false;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final neutralFg =
        isDark ? const Color(0xFFB8C4CA) : const Color(0xFF4B5563);
    const deleteRed = Color(0xFFE53935);

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text(
            'Are You Sure You Want To Delete Your account',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          content: const Text(
            'This permanently deletes your account data from this device and the database.',
          ),
          actions: [
            TextButton(
              onPressed: deleting ? null : () => Navigator.of(ctx).pop(),
              style: TextButton.styleFrom(
                foregroundColor: neutralFg,
              ),
              child: const Text(
                'No',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: deleteRed,
                foregroundColor: Colors.white,
              ),
              onPressed: deleting
                  ? null
                  : () async {
                      setDialogState(() => deleting = true);
                      final messenger = ScaffoldMessenger.maybeOf(context);
                      final res = await state.deleteCurrentAccount();
                      if (!context.mounted) return;
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute<void>(
                          builder: (_) => const OnboardingScreen(
                            isAlreadyAuthenticated: false,
                          ),
                        ),
                        (_) => false,
                      );
                      final message = res.deletedFromAuth
                          ? 'Your account and data have been deleted.'
                          : (res.error != null
                              ? 'Local account data deleted. Server note: ${res.error}'
                              : 'Account data cleared from device and database.');
                      messenger?.showSnackBar(SnackBar(content: Text(message)));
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
                  : const Text(
                      'Yes',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
            ),
          ],
        ),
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
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final segTrack =
        isDark ? AppColors.darkSurfaceAlt : AppColors.lightSurfaceAlt;
    final s = state.settings;
    final eval = state.swordEvaluation;
    final displayName = state.account.displayName.isNotEmpty
        ? state.account.displayName
        : 'Scholar';
    final blockedCount = state.selectedBlockedPackages.length;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 152),
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 16),
            child: Text(
              'Settings',
              style: TextStyle(
                fontSize: 33,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.9,
              ),
            ),
          ),
          Material(
            color: surface,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _editDisplayName(context, state),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
                child: Row(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: segTrack,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: SwordEmblem(
                          rank: eval.currentRank,
                          size: 52,
                          scale: 1.38,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            state.account.email.isNotEmpty
                                ? state.account.email
                                : 'Lv ${eval.currentRank.level} · ${eval.currentRank.name}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12.5, color: muted),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: muted.withAlpha(170),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 22),

          const _IosSectionHeader('App Blocker'),
          _IosGroupedCard(
            rows: [
              _IosNavRow(
                icon: Icons.shield_rounded,
                badgeColor: const Color(0xFFE45740),
                title: 'Blocked Apps',
                trailingText: state.canEditBlockedApps
                    ? '$blockedCount selected'
                    : 'Locked ($blockedCount)',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AppBlockerScreen(),
                  ),
                ),
              ),
            ],
          ),
          _IosSectionFooter(
            state.canEditBlockedApps
                ? 'Choose apps to lock during focus blocks. Changes lock automatically while a session runs.'
                : 'A focus session is active, so app selections are locked until the session ends.',
          ),

          const _IosSectionHeader('Focus & Pomodoro'),
          _IosGroupedCard(
            rows: [
              _IosNavRow(
                icon: Icons.timer_rounded,
                badgeColor: const Color(0xFFFF6B4A),
                title: 'Focus Plan & Journey',
                trailingText: state.studyPlan.displayName,
                onTap: () => _showPomodoroLevelSheet(context, state),
              ),
              _IosNavRow(
                icon: Icons.layers_rounded,
                badgeColor: const Color(0xFF1F9D88),
                title: 'Session Length',
                trailingText:
                    '${state.selectedBlockCount}× · ${state.nextSessionPlannedMinutes}m',
                onTap: () => _showSessionLengthSheet(context, state),
              ),
              _IosNavRow(
                icon: Icons.flag_rounded,
                badgeColor: const Color(0xFFF5A524),
                title: 'Daily Focus Goal',
                trailingText: '${state.dailyGoalHours}h / day',
                onTap: () => _showDailyGoalSheet(context, state),
              ),
            ],
          ),
          _IosSectionFooter(
            state.hasSessionInProgress
                ? 'Active session locked at ${state.formatDurationCompact(state.totalSessionPlannedSeconds)} total. Journey: ${state.journeyStudyDays} study days · ${state.journeyProgressHeadline}.'
                : '${state.journeyStudyDays} study days logged · ${state.journeyProgressHeadline}. Missed days don’t reset your journey. Next session: ${state.nextSessionPlannedMinutes}m total (${state.currentStudyBlockMinutes}m focus / ${state.currentBreakBlockMinutes}m break).',
          ),

          const _IosSectionHeader('Appearance'),
          Material(
            color: surface,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      _IosIconBadge(
                        icon: Icons.contrast_rounded,
                        color: Color(0xFF5856D6),
                      ),
                      SizedBox(width: 14),
                      Text(
                        'Theme & App Icon',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  CupertinoSlidingSegmentedControl<AppThemePreference>(
                    groupValue: state.themePreference,
                    backgroundColor: segTrack,
                    thumbColor:
                        isDark ? AppColors.darkSurfaceElevated : Colors.white,
                    onValueChanged: (pref) {
                      if (pref != null) {
                        HapticFeedback.selectionClick();
                        state.setThemePreference(pref);
                      }
                    },
                    children: const {
                      AppThemePreference.system: Padding(
                        padding: EdgeInsets.symmetric(vertical: 6),
                        child: Text(
                          'System',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      AppThemePreference.dark: Padding(
                        padding: EdgeInsets.symmetric(vertical: 6),
                        child: Text(
                          'Dark',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      AppThemePreference.light: Padding(
                        padding: EdgeInsets.symmetric(vertical: 6),
                        child: Text(
                          'Light',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    },
                  ),
                ],
              ),
            ),
          ),
          const _IosSectionFooter(
            'Follows your device mode by default. Home screen icon swaps automatically when leaving Riodart.',
          ),

          const _IosSectionHeader('Account & Privacy'),
          _IosGroupedCard(
            rows: [
              _IosSwitchRow(
                icon: Icons.leaderboard_rounded,
                badgeColor: const Color(0xFF30B057),
                title: 'Show on Leaderboard',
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
              ),
              _IosNavRow(
                icon: Icons.mark_email_read_rounded,
                badgeColor: const Color(0xFFE45740),
                title: "Parent's Email",
                subtitle: state.account.parentEmail.isNotEmpty
                    ? state.account.parentEmail
                    : 'Not set',
                onTap: () => _editParentEmail(context, state),
              ),
            ],
          ),
          const _IosSectionFooter(
            'Parent email receives your 6-digit Emergency Stop verification code.',
          ),

          const _IosSectionHeader('Dashboard'),
          _IosGroupedCard(
            rows: [
              _IosSwitchRow(
                icon: Icons.bar_chart_rounded,
                badgeColor: const Color(0xFF0A84FF),
                title: 'Stats Summary Cards',
                value: s.showStatsBanner,
                onChanged: (v) =>
                    state.updateSettings(s.copyWith(showStatsBanner: v)),
              ),
              _IosSwitchRow(
                icon: Icons.donut_large_rounded,
                badgeColor: const Color(0xFFAF52DE),
                title: 'Weekly Rhythm Rings',
                value: s.showWeeklyOverview,
                onChanged: (v) =>
                    state.updateSettings(s.copyWith(showWeeklyOverview: v)),
              ),
              _IosSwitchRow(
                icon: Icons.show_chart_rounded,
                badgeColor: const Color(0xFF32ADE6),
                title: 'Analytics & Rankings',
                value: s.showExtraInfo,
                onChanged: (v) =>
                    state.updateSettings(s.copyWith(showExtraInfo: v)),
              ),
              _IosSwitchRow(
                icon: Icons.picture_in_picture_alt_rounded,
                badgeColor: const Color(0xFFFF9F0A),
                title: 'Floating Timer Popup',
                value: s.enableSystemOverlay,
                onChanged: (v) =>
                    state.updateSettings(s.copyWith(enableSystemOverlay: v)),
              ),
            ],
          ),
          const SizedBox(height: 22),

          const _IosSectionHeader('Permissions & Sync'),
          _IosGroupedCard(
            rows: [
              _IosNavRow(
                icon: Icons.insights_rounded,
                badgeColor: const Color(0xFFFFB020),
                title: 'Usage Access',
                trailingText: state.hasUsagePermission ? 'On' : 'Off',
                onTap: state.requestUsageAccess,
              ),
              _IosNavRow(
                icon: Icons.layers_outlined,
                badgeColor: const Color(0xFF5E5CE6),
                title: 'Display Over Apps',
                trailingText: state.hasOverlayPermission ? 'On' : 'Off',
                onTap: state.requestOverlayAccess,
              ),
              _IosNavRow(
                icon: Icons.accessibility_new_rounded,
                badgeColor: const Color(0xFF34C759),
                title: 'Accessibility Blocker',
                trailingText:
                    state.hasAccessibilityPermission ? 'Active' : 'Off',
                onTap: state.requestAccessibilityAccess,
              ),
              _IosNavRow(
                icon: Icons.notifications_active_rounded,
                badgeColor: const Color(0xFFFF375F),
                title: 'Notifications',
                trailingText: state.hasNotificationPermission ? 'On' : 'Off',
                onTap: state.requestNotificationAccess,
              ),
              _IosNavRow(
                icon: Icons.alarm_rounded,
                badgeColor: const Color(0xFFFF9500),
                title: 'Exact Alarms',
                trailingText: state.hasExactAlarmPermission ? 'On' : 'Off',
                onTap: state.requestExactAlarmAccess,
              ),
              _IosNavRow(
                icon: Icons.cloud_upload_rounded,
                badgeColor: const Color(0xFF007AFF),
                title: 'Sync Focus Sessions',
                trailingText: state.unsyncedFocusSeconds > 0
                    ? '${state.formatDurationCompact(state.unsyncedFocusSeconds)} left'
                    : 'Synced',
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
          const SizedBox(height: 24),

          Material(
            color: surface,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _confirmSignOut(context, state),
              child: const SizedBox(
                height: 50,
                child: Center(
                  child: Text(
                    'Log Out',
                    style: TextStyle(
                      color: AppColors.coral,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Material(
            color: const Color(0xFFE53935).withAlpha(isDark ? 36 : 20),
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _confirmDeleteAccount(context, state),
              child: const SizedBox(
                height: 50,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.delete_forever_rounded,
                      color: Color(0xFFE53935),
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Delete Account',
                      style: TextStyle(
                        color: Color(0xFFE53935),
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Material(
            color: surface,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _confirmResetProgress(context, state),
              child: SizedBox(
                height: 48,
                child: Center(
                  child: Text(
                    'Reset Local Study Progress',
                    style: TextStyle(
                      color: muted,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          const RiodartBannerAd(),
        ],
      ),
    );
  }
}

class _IosSectionHeader extends StatelessWidget {
  final String text;

  const _IosSectionHeader(this.text);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 7),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: color,
        ),
      ),
    );
  }
}

class _IosSectionFooter extends StatelessWidget {
  final String text;

  const _IosSectionFooter(this.text);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 7, 16, 22),
      child: Text(
        text,
        style: TextStyle(fontSize: 11.5, color: color, height: 1.35),
      ),
    );
  }
}

class _IosIconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;

  const _IosIconBadge({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 29,
      height: 29,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, size: 17.5, color: Colors.white),
    );
  }
}

class _IosGroupedCard extends StatelessWidget {
  final List<Widget> rows;

  const _IosGroupedCard({required this.rows});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final divider = isDark ? AppColors.darkDivider : AppColors.lightDivider;

    return Material(
      color: surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: List.generate(rows.length, (i) {
          return Column(
            children: [
              rows[i],
              if (i < rows.length - 1)
                Divider(
                  height: 0.5,
                  thickness: 0.5,
                  indent: 57,
                  endIndent: 0,
                  color: divider,
                ),
            ],
          );
        }),
      ),
    );
  }
}

class _IosNavRow extends StatelessWidget {
  final IconData icon;
  final Color badgeColor;
  final String title;
  final String? subtitle;
  final String? trailingText;
  final VoidCallback onTap;

  const _IosNavRow({
    required this.icon,
    required this.badgeColor,
    required this.title,
    this.subtitle,
    this.trailingText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 50),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              _IosIconBadge(icon: icon, color: badgeColor),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: muted),
                      ),
                  ],
                ),
              ),
              if (trailingText != null) ...[
                const SizedBox(width: 8),
                Text(
                  trailingText!,
                  style: TextStyle(
                    fontSize: 14,
                    color: muted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: muted.withAlpha(160),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IosSwitchRow extends StatelessWidget {
  final IconData icon;
  final Color badgeColor;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _IosSwitchRow({
    required this.icon,
    required this.badgeColor,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeGreen =
        isDark ? const Color(0xFF30D158) : const Color(0xFF34C759);

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 50),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 7, 12, 7),
        child: Row(
          children: [
            _IosIconBadge(icon: icon, color: badgeColor),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            CupertinoSwitch(
              value: value,
              activeTrackColor: activeGreen,
              onChanged: (v) {
                HapticFeedback.selectionClick();
                onChanged(v);
              },
            ),
          ],
        ),
      ),
    );
  }
}
