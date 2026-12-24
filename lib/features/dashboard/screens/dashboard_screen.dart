import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/features/dashboard/widgets/ad_space_widget.dart';
import 'package:riodart/services/app_state.dart';
import 'package:riodart/services/sword_engine.dart';
import 'package:riodart/widgets/premium_charts.dart';
import 'package:riodart/widgets/riodart_logo.dart';
import 'package:riodart/widgets/sword_emblem.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  void _showSwordArsenal(BuildContext context, AppState state) {
    final eval = state.swordEvaluation;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.92,
        builder: (_, ctrl) => ListView.builder(
          controller: ctrl,
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
          itemCount: SwordEngine.ranks.length + 1,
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
                      'Current: ${eval.currentRank.name} · ${state.formattedTotalStudyTime} focused · ${eval.totalXp} XP',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              );
            }
            final rank = SwordEngine.ranks[i - 1];
            final unlocked = eval.totalFocusHours >= rank.requiredHours;
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: Opacity(
                  opacity: unlocked ? 1.0 : 0.35,
                  child: SwordEmblem(rank: rank, size: 46, animate: unlocked),
                ),
                title: Text(
                  'Lv ${rank.level} · ${rank.name} (${rank.title})',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text('${rank.requiredHours.toInt()}h · ${rank.perkSummary}'),
                trailing: Icon(
                  unlocked ? Icons.verified_rounded : Icons.lock_outline_rounded,
                  color: unlocked ? rank.accent : null,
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
        title: Text(editId == null ? 'Add Focus Task' : 'Edit Task'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'e.g. Finish Calculus Ch 4'),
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
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final eval = state.swordEvaluation;
    final s = state.settings;
    final name = state.account.displayName.isNotEmpty
        ? state.account.displayName
        : 'Scholar';

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () async {
          await state.refreshPermissionsAndScreenTime();
          await state.syncPendingSessions();
          await state.refreshLeaderboard();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 148),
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
                      Text(
                        '${state.studyPlan.displayName} · Goal ${state.dailyGoalHours}h/day',
                        style: TextStyle(fontSize: 12, color: muted),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.amber.withAlpha(isDark ? 36 : 28),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: AppColors.amber.withAlpha(120)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.local_fire_department_rounded,
                          size: 16, color: AppColors.amber),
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

            // Hero Focus & Sword Rank Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: accent.withAlpha(95)),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark
                      ? [const Color(0xFF152A34), AppColors.darkSurface]
                      : [const Color(0xFFE7F2EE), AppColors.lightSurface],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    onTap: () => _showSwordArsenal(context, state),
                    child: Row(
                      children: [
                        SwordEmblem(rank: eval.currentRank, size: 70),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Lv ${eval.currentRank.level} · ${eval.currentRank.name}',
                                style: TextStyle(
                                  fontSize: 12,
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
                                  minHeight: 6,
                                  backgroundColor:
                                      (isDark ? Colors.white : Colors.black)
                                          .withAlpha(24),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    eval.currentRank.accent,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                eval.nextRank != null
                                    ? '${eval.totalXp} XP · Next: ${eval.nextRank!.name} (${eval.nextRank!.requiredHours.toInt()}h)'
                                    : '${eval.totalXp} XP · Max rank reached',
                                style: TextStyle(fontSize: 11, color: muted),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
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
                                color: accent,
                              ),
                            ),
                            Text(
                              state.formattedTimer,
                              style: const TextStyle(
                                fontSize: 34,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -1,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ),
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
                        label: Text(state.isTimerRunning ? 'Pause' : 'Focus'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ...state.pomodoroPresets.map((p) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ActionChip(
                                label: Text('${p.blockCount}× · ${p.totalMinutes}m'),
                                onPressed: () =>
                                    state.selectPomodoroBlockCount(p.blockCount),
                              ),
                            )),
                        ActionChip(
                          avatar: const Icon(Icons.bolt_rounded, size: 16),
                          label: const Text('10m Sprint'),
                          onPressed: () => state.startQuickSprint(10),
                        ),
                        const SizedBox(width: 8),
                        ActionChip(
                          avatar: const Icon(Icons.fullscreen_rounded, size: 16),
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

            // Weekly Goal Rings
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
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Stats Bento Row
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
                      label: 'Blocks Done',
                      value: '${state.displayedCompletedBlocks}',
                      icon: Icons.layers_outlined,
                      accent: AppColors.amber,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatMiniCard(
                      label: 'Shielded',
                      value: '${state.selectedBlockedPackages.length}',
                      icon: Icons.shield_outlined,
                      accent: AppColors.coral,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],

            // Usage Permission Nudge
            if (!state.hasUsagePermission) ...[
              Card(
                child: ListTile(
                  leading: const Icon(Icons.insights_rounded, color: AppColors.amber),
                  title: const Text(
                    'Enable Usage Access',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                  subtitle: const Text(
                    'Unlocks real screen-time tracking vs. focus curves.',
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: TextButton(
                    onPressed: state.requestUsageAccess,
                    child: const Text('Grant'),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Focus vs Screen Time Chart + Top Scholars preview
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
                              'Top Scholars',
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
                        ...state.leaderboard.take(3).map(
                              (r) => Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 26,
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
                                              : FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      state.formatDurationCompact(
                                          r.totalFocusSeconds),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ],

            // Tasks Card
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Today’s Targets',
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
                          'No tasks yet. Tap + to lock in your next target.',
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
            const SizedBox(height: 16),

            // Permanent Sponsored Banner Ad Slot (no Settings toggle to hide)
            const AdSpaceWidget(),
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
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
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

