import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart' hide AppState;
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/features/dashboard/widgets/floating_timer_overlay.dart';
import 'package:riodart/services/app_state.dart';
import 'package:riodart/services/sword_engine.dart';
import 'package:riodart/widgets/ad_widgets.dart';
import 'package:riodart/widgets/premium_charts.dart';
import 'package:riodart/widgets/riodart_logo.dart';
import 'package:riodart/widgets/sword_emblem.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (lifecycle == AppLifecycleState.resumed && mounted) {
      final state = AppStateScope.of(context);
      state.reconcileBackgroundTimer();
      state.refreshPermissionsAndScreenTime();
      state.syncPendingSessions();
      state.checkDailyStatusOnResume();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _showSwordArsenal(BuildContext context, AppState state) {
    final eval = state.swordEvaluation;
    final et = eval.eternal;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        maxChildSize: 0.94,
        builder: (_, ctrl) => ListView.builder(
          controller: ctrl,
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
          itemCount: SwordEngine.ranks.length + 2,
          itemBuilder: (_, i) {
            if (i == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Sword Arsenal',
                      style:
                          TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                    ),
                    Text(
                      '${eval.currentRank.name} · ${state.formattedTotalStudyTime} focused · ${eval.totalXp} XP',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              );
            }
            if (i == 1) {
              return Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.darkMint.withAlpha(24),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Eternal Sword Requirements',
                      style:
                          TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    _ReqBar(
                      label: 'Lifetime focused hours',
                      valueText:
                          '${et.lifetimeHours.toStringAsFixed(1)} / 300h',
                      progress: (et.lifetimeHours / 300.0)
                          .clamp(0.0, 1.0)
                          .toDouble(),
                      met: et.hoursMet,
                    ),
                    _ReqBar(
                      label: 'Consistent study weeks',
                      valueText: '${et.consistentWeeks} / 12 wks',
                      progress: (et.consistentWeeks / 12.0)
                          .clamp(0.0, 1.0)
                          .toDouble(),
                      met: et.weeksMet,
                    ),
                    _ReqBar(
                      label: 'Weeks under 9h distracting apps',
                      valueText: '${et.lowDistractionWeeks} / 8 wks',
                      progress: (et.lowDistractionWeeks / 8.0)
                          .clamp(0.0, 1.0)
                          .toDouble(),
                      met: et.cleanWeeksMet,
                    ),
                  ],
                ),
              );
            }
            final rank = SwordEngine.ranks[i - 2];
            final unlocked = rank.level == 10
                ? et.allMet
                : eval.totalFocusHours >= rank.requiredHours;
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  children: [
                    Opacity(
                      opacity: unlocked ? 1.0 : 0.35,
                      child: SwordEmblem(
                        rank: rank,
                        size: 60,
                        animate: unlocked,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Lv ${rank.level} · ${rank.name} (${rank.title})',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            rank.level == 10
                                ? rank.perkSummary
                                : '${rank.requiredHours.toInt()}h · ${rank.perkSummary}',
                            style: TextStyle(fontSize: 12, color: muted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      unlocked
                          ? Icons.verified_rounded
                          : Icons.lock_outline_rounded,
                      color: unlocked ? rank.accent : null,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _showTaskDialog(BuildContext context, AppState state,
      {String? editId, String initial = ''}) {
    final ctrl = TextEditingController(text: initial);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(editId == null ? 'Add Focus Target' : 'Edit Target'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration:
              const InputDecoration(hintText: 'e.g. Finish Calculus Ch 4'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (editId == null) {
                state.addTask(ctrl.text);
              } else {
                state.editTask(editId, ctrl.text);
              }
              Navigator.of(ctx).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final surfaceAlt =
        isDark ? AppColors.darkSurfaceAlt : AppColors.lightSurfaceAlt;
    final divider = isDark ? AppColors.darkDivider : AppColors.lightDivider;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final eval = state.swordEvaluation;
    final s = state.settings;
    final name = state.account.displayName.isNotEmpty
        ? state.account.displayName
        : 'Scholar';

    final dayStats = state.selectedDayStats;
    final double goalPct = state.dailyGoalHours <= 0
        ? 0.0
        : (dayStats.focusHours / state.dailyGoalHours)
            .clamp(0.0, 1.0)
            .toDouble();
    final int goalPctRounded = (goalPct * 100).round();
    final String goalBadgeText = goalPct >= 1.0
        ? 'Goal met'
        : (dayStats.focusHours > 0 && goalPctRounded == 0
            ? '<1% of ${state.dailyGoalHours}h goal'
            : '$goalPctRounded% of ${state.dailyGoalHours}h goal');

    final double? dayTopPct = state.selectedDayTopPercentile;
    final studyDays = state.journeyStudyDays;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () async {
          await state.refreshPermissionsAndScreenTime();
          await state.syncPendingSessions();
          await state.refreshLeaderboard();
          state.checkDailyStatusOnResume();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 152),
          children: [
            // Header
            Row(
              children: [
                const RiodartLogo(size: 32),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hey, $name',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.4,
                        ),
                      ),
                      GestureDetector(
                        onTap: () =>
                            state.setDestination(AppDestination.settings),
                        child: Text(
                          '${state.studyPlan.displayName} · Goal ${state.dailyGoalHours}h/day ›',
                          style: TextStyle(fontSize: 12, color: muted),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.amber.withAlpha(isDark ? 34 : 26),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.local_fire_department_rounded,
                          size: 15, color: AppColors.amber),
                      const SizedBox(width: 4),
                      Text(
                        '${state.currentStreak}d',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Hero Focus & Sword Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark
                      ? [const Color(0xFF142731), surface]
                      : [const Color(0xFFE5F0EB), surface],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _showSwordArsenal(context, state),
                    child: Row(
                      children: [
                        SwordEmblem(
                          rank: eval.currentRank,
                          size: 84,
                          spinOnLoad: true,
                          scale: 1.42,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Lv ${eval.currentRank.level} · ${eval.currentRank.name}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: eval.currentRank.accent,
                                ),
                              ),
                              Text(
                                eval.currentRank.title,
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: eval.progressToNext,
                                  minHeight: 5,
                                  backgroundColor:
                                      (isDark ? Colors.white : Colors.black)
                                          .withAlpha(22),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    eval.currentRank.accent,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                eval.nextRank != null
                                    ? '${eval.totalXp} XP · Next: ${eval.nextRank!.name}'
                                    : '${eval.totalXp} XP · Eternal reached',
                                style: TextStyle(fontSize: 11, color: muted),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              state.currentPhaseLabel,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: state.currentSegment.isBreak
                                    ? AppColors.coral
                                    : accent,
                              ),
                            ),
                            Text(
                              state.formattedTimer,
                              style: const TextStyle(
                                fontSize: 38,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -1.4,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          FilledButton.icon(
                            onPressed: () {
                              HapticFeedback.mediumImpact();
                              state.toggleTimerRunning();
                            },
                            icon: Icon(
                              state.isTimerRunning
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                            ),
                            label: Text(
                                state.isTimerRunning ? 'Pause' : 'Start Focus'),
                          ),
                          if (state.isTimerRunning) ...[
                            const SizedBox(height: 6),
                            TextButton.icon(
                              onPressed: () =>
                                  showRiodartEmergencyStopDialog(context, state),
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                foregroundColor: AppColors.coral,
                              ),
                              icon: const Icon(Icons.emergency_rounded,
                                  size: 16),
                              label: const Text(
                                'Emergency Stop',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TotalSessionSegmentBar(state: state, height: 7),
                  const SizedBox(height: 6),
                  Text(
                    'Total ${state.formatDurationCompact(state.totalSessionPlannedSeconds)} · Focus counted ${state.formatDurationCompact(state.totalSessionFocusOnlySeconds)} (breaks excluded)',
                    style: TextStyle(fontSize: 11, color: muted),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ...state.pomodoroPresets.map((p) {
                          final activeCount = state.activeSegments
                              .where((seg) => !seg.isBreak)
                              .length;
                          final sel = activeCount == p.blockCount;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label:
                                  Text('${p.blockCount}× · ${p.totalMinutes}m'),
                              selected: sel,
                              onSelected: state.hasSessionInProgress
                                  ? null
                                  : (_) => state
                                      .selectPomodoroBlockCount(p.blockCount),
                            ),
                          );
                        }),
                        ActionChip(
                          avatar: const Icon(Icons.tune_rounded, size: 15),
                          label: const Text('Levels'),
                          onPressed: () =>
                              state.setDestination(AppDestination.settings),
                        ),
                        const SizedBox(width: 8),
                        ActionChip(
                          avatar:
                              const Icon(Icons.fullscreen_rounded, size: 16),
                          label: const Text('Zen Mode'),
                          onPressed: () =>
                              state.setOverlayMode(TimerOverlayMode.fullscreen),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Focus Journey Milestone Card
            Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => state.setDestination(AppDestination.settings),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            state.studyPlan == StudyPlanType.commonGround
                                ? Icons.emoji_events_rounded
                                : Icons.route_rounded,
                            size: 18,
                            color: state.studyPlan == StudyPlanType.commonGround
                                ? AppColors.gold
                                : accent,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Focus Journey',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text(
                            '$studyDays / ${AppState.commonGroundMilestoneDays}d',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: accent,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${state.studyPlan.displayName} · ${state.journeyProgressHeadline}',
                        style: TextStyle(fontSize: 12, color: muted),
                      ),
                      const SizedBox(height: 12),
                      _JourneyMilestoneTrack(
                        progress: state.journeyOverallProgress,
                        studyDays: studyDays,
                        accent: accent,
                        trackColor: surfaceAlt,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _JourneyStepLabel(
                            label: 'Start',
                            sublabel: '0d',
                            reached: true,
                            accent: accent,
                            muted: muted,
                          ),
                          _JourneyStepLabel(
                            label: 'Developer',
                            sublabel: '14d',
                            reached:
                                studyDays >= AppState.developerMilestoneDays,
                            accent: accent,
                            muted: muted,
                          ),
                          _JourneyStepLabel(
                            label: 'Achiever',
                            sublabel: '35d',
                            reached:
                                studyDays >= AppState.achieverMilestoneDays,
                            accent: accent,
                            muted: muted,
                          ),
                          _JourneyStepLabel(
                            label: 'Common',
                            sublabel: '60d',
                            reached:
                                studyDays >= AppState.commonGroundMilestoneDays,
                            accent: AppColors.gold,
                            muted: muted,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Missed days never reset your journey · Tap to change plan',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: muted.withAlpha(200),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Weekly Rhythm + Selected Day Detailed Stats + Daily Top Percentile
            if (s.showWeeklyOverview) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Weekly Rhythm',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            state.formatDurationCompact(
                                state.selectedDayFocusSeconds),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: accent,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      WeeklyGoalRings(
                        days: state.weeklyStats,
                        selectedIndex: state.selectedDayIndex,
                        goalHours: state.dailyGoalHours,
                        onSelect: state.selectDay,
                      ),
                      const SizedBox(height: 12),
                      Divider(height: 0.5, thickness: 0.5, color: divider),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Text(
                            state.selectedDayLabel,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: (goalPct >= 1.0 ? AppColors.gold : accent)
                                  .withAlpha(isDark ? 34 : 24),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              goalBadgeText,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: goalPct >= 1.0 ? AppColors.gold : accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: (dayTopPct != null ? AppColors.gold : accent)
                              .withAlpha(isDark ? 26 : 18),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.emoji_events_rounded,
                              size: 15,
                              color:
                                  dayTopPct != null ? AppColors.gold : muted,
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                dayTopPct != null
                                    ? "You're in the top ${dayTopPct % 1 == 0 ? dayTopPct.toInt() : dayTopPct.toStringAsFixed(1)}% for ${state.selectedDayLabel.toLowerCase()}"
                                    : (dayStats.focusHours > 0
                                        ? 'Syncing your daily percentile rank...'
                                        : 'Focus on this day to earn a Top % rank'),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: dayTopPct != null
                                      ? AppColors.gold
                                      : muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: goalPct,
                          minHeight: 4.5,
                          backgroundColor: surfaceAlt,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            goalPct >= 1.0 ? AppColors.gold : accent,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _DayStatPill(
                            label: 'Focus',
                            value: state.formatHoursCompact(dayStats.focusHours),
                            bg: surfaceAlt,
                            muted: muted,
                            valueColor: accent,
                          ),
                          const SizedBox(width: 6),
                          _DayStatPill(
                            label: 'Sessions',
                            value: '${dayStats.completedSessions}',
                            bg: surfaceAlt,
                            muted: muted,
                            valueColor: AppColors.amber,
                          ),
                          const SizedBox(width: 6),
                          _DayStatPill(
                            label: 'Screen',
                            value: state
                                .formatHoursCompact(dayStats.totalScreenHours),
                            bg: surfaceAlt,
                            muted: muted,
                          ),
                          const SizedBox(width: 6),
                          _DayStatPill(
                            label: 'Distract',
                            value: state
                                .formatHoursCompact(dayStats.distractingHours),
                            bg: surfaceAlt,
                            muted: muted,
                            valueColor: AppColors.coral,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Stats Summary Row
            if (s.showStatsBanner) ...[
              Row(
                children: [
                  Expanded(
                    child: _StatMiniCard(
                      label: 'Total Focus',
                      value: state.formattedTotalStudyTime,
                      icon: Icons.timer_outlined,
                      accent: accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatMiniCard(
                      label: 'Sessions',
                      value: '${state.displayedCompletedBlocks}',
                      icon: Icons.layers_outlined,
                      accent: AppColors.amber,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatMiniCard(
                      label: 'Screen Today',
                      value: state
                          .formatDurationCompact(state.todayTotalScreenSeconds),
                      icon: Icons.smartphone_rounded,
                      accent: AppColors.coral,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],

            if (!state.hasUsagePermission) ...[
              Card(
                child: ListTile(
                  leading: const Icon(Icons.insights_rounded,
                      color: AppColors.amber),
                  title: const Text(
                    'Enable Usage Access',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                  subtitle: Text(
                    'Needed to record your complete daily screen time.',
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                  trailing: TextButton(
                    onPressed: state.requestUsageAccess,
                    child: const Text('Grant'),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            const RiodartNativeAd(templateType: TemplateType.medium),
            const SizedBox(height: 12),

            if (s.showExtraInfo) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Focus vs. Screen Time (14 Days)',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      FocusVsScreenChart(
                        points: state.performanceData,
                        formatHours: state.formatHoursCompact,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (state.leaderboard.isNotEmpty) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              "Today's Top Scholars",
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const Spacer(),
                            TextButton(
                              onPressed: () => state
                                  .setDestination(AppDestination.leaderboard),
                              child: const Text('See All'),
                            ),
                          ],
                        ),
                        ...state.leaderboard.take(3).map((r) {
                          final rankEval = SwordEngine.evaluate(
                            totalFocusHours: r.totalFocusSeconds / 3600.0,
                            consistentStudyWeeks: 0,
                            weeksUnder9hDistracting: 0,
                            totalXp: 0,
                          );
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 28,
                                  child: Text(
                                    '#${r.rank}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: r.rank == 1
                                          ? AppColors.gold
                                          : accent,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    r.displayName,
                                    style: TextStyle(
                                      fontWeight: r.isCurrentUser
                                          ? FontWeight.w900
                                          : FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Text(
                                  state.formatDurationCompact(
                                      r.totalFocusSeconds),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                SwordEmblem(
                                  rank: rankEval.currentRank,
                                  size: 40,
                                  animate: false,
                                  continuousSpin: r.isCurrentUser,
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ],

            // Targets Card
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          "Today's Targets",
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: () => _showTaskDialog(context, state),
                          icon: const Icon(Icons.add_circle_outline_rounded),
                        ),
                      ],
                    ),
                    if (state.tasks.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          'No targets yet. Tap + to set your focus goal.',
                          style: TextStyle(fontSize: 12.5, color: muted),
                        ),
                      )
                    else
                      ...state.tasks.map(
                        (t) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Checkbox(
                            value: t.isCompleted,
                            onChanged: (_) => state.toggleTask(t.id),
                          ),
                          title: Text(
                            t.title,
                            style: TextStyle(
                              decoration: t.isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                onPressed: () => _showTaskDialog(
                                  context,
                                  state,
                                  editId: t.id,
                                  initial: t.title,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded,
                                    size: 18),
                                onPressed: () => state.deleteTask(t.id),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _JourneyMilestoneTrack extends StatelessWidget {
  final double progress;
  final int studyDays;
  final Color accent;
  final Color trackColor;

  const _JourneyMilestoneTrack({
    required this.progress,
    required this.studyDays,
    required this.accent,
    required this.trackColor,
  });

  @override
  Widget build(BuildContext context) {
    final milestones = <({int days, Color color})>[
      (days: 0, color: accent),
      (days: AppState.developerMilestoneDays, color: accent),
      (days: AppState.achieverMilestoneDays, color: accent),
      (days: AppState.commonGroundMilestoneDays, color: AppColors.gold),
    ];

    return LayoutBuilder(
      builder: (_, constraints) {
        final w = constraints.maxWidth;
        const dotSize = 10.0;
        final usableW = (w - dotSize).clamp(1.0, double.infinity);

        return SizedBox(
          height: 14,
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              Positioned(
                left: 0,
                right: 0,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 5.5,
                    backgroundColor: trackColor,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      studyDays >= AppState.commonGroundMilestoneDays
                          ? AppColors.gold
                          : accent,
                    ),
                  ),
                ),
              ),
              ...milestones.map((m) {
                final frac = m.days / AppState.commonGroundMilestoneDays;
                final reached = studyDays >= m.days;
                return Positioned(
                  left: usableW * frac,
                  child: Container(
                    width: dotSize,
                    height: dotSize,
                    decoration: BoxDecoration(
                      color: reached ? m.color : trackColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}

class _JourneyStepLabel extends StatelessWidget {
  final String label;
  final String sublabel;
  final bool reached;
  final Color accent;
  final Color muted;

  const _JourneyStepLabel({
    required this.label,
    required this.sublabel,
    required this.reached,
    required this.accent,
    required this.muted,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: reached ? FontWeight.w800 : FontWeight.w600,
            color: reached ? accent : muted,
          ),
        ),
        Text(
          sublabel,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
            color: muted,
          ),
        ),
      ],
    );
  }
}

class _DayStatPill extends StatelessWidget {
  final String label;
  final String value;
  final Color bg;
  final Color muted;
  final Color? valueColor;

  const _DayStatPill({
    required this.label,
    required this.value,
    required this.bg,
    required this.muted,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: valueColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10, color: muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatMiniCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  const _StatMiniCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        child: Column(
          children: [
            Icon(icon, size: 18, color: accent),
            const SizedBox(height: 6),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 10.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReqBar extends StatelessWidget {
  final String label;
  final String valueText;
  final double progress;
  final bool met;

  const _ReqBar({
    required this.label,
    required this.valueText,
    required this.progress,
    required this.met,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                met ? Icons.check_circle_rounded : Icons.circle_outlined,
                size: 14,
                color: met ? AppColors.darkMint : AppColors.amber,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(label, style: const TextStyle(fontSize: 12)),
              ),
              Text(
                valueText,
                style:
                    const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              valueColor: AlwaysStoppedAnimation<Color>(
                met ? AppColors.darkMint : AppColors.amber,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
