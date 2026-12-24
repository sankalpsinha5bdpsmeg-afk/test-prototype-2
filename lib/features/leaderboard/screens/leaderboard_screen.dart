import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/models/study_models.dart';
import 'package:riodart/services/app_state.dart';
import 'package:riodart/services/sword_engine.dart';
import 'package:riodart/widgets/sword_emblem.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppStateScope.of(context).refreshLeaderboard();
    });
  }

  Color _medalColor(int rank) {
    if (rank == 1) return AppColors.gold;
    if (rank == 2) return AppColors.silver;
    if (rank == 3) return AppColors.bronze;
    return AppColors.darkTextSecondary;
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final rows = state.leaderboard;

    LeaderboardRow? me;
    for (final r in rows) {
      if (r.isCurrentUser) {
        me = r;
        break;
      }
    }

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: state.refreshLeaderboard,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 140),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rankings',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                      ),
                      Text(
                        'Live focus leaderboard synced from Supabase.',
                        style: TextStyle(fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: state.refreshLeaderboard,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (me != null) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: accent.withAlpha(isDark ? 34 : 24),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: accent.withAlpha(110)),
                ),
                child: Row(
                  children: [
                    SwordEmblem(
                      rank: state.swordEvaluation.currentRank,
                      size: 46,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Your Position: #${me.rank}',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: accent,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            'Top ${me.topPercentile.toStringAsFixed(0)}% · ${state.formatDurationCompact(me.totalFocusSeconds)} focused',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      state.account.showOnLeaderboard
                          ? Icons.visibility_rounded
                          : Icons.visibility_off_rounded,
                      size: 18,
                      color: muted,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (state.isLeaderboardLoading && rows.isEmpty)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (state.leaderboardError != null && rows.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Icon(Icons.cloud_off_rounded,
                          color: AppColors.coral, size: 32),
                      const SizedBox(height: 8),
                      Text(
                        state.leaderboardError!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: state.refreshLeaderboard,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              )
            else if (rows.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(26),
                  child: Text(
                    'No rankings available yet. Complete a focus session to claim your spot on the board!',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: muted),
                  ),
                ),
              )
            else ...[
              if (rows.length >= 3) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: _PodiumTile(
                        row: rows[1],
                        color: AppColors.silver,
                        height: 104,
                        state: state,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _PodiumTile(
                        row: rows[0],
                        color: AppColors.gold,
                        height: 126,
                        state: state,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _PodiumTile(
                        row: rows[2],
                        color: AppColors.bronze,
                        height: 92,
                        state: state,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
              ],
              ...rows.map((r) {
                final eval = SwordEngine.evaluate(
                  totalFocusHours: r.totalFocusSeconds / 3600.0,
                  daysWithTwoPlusSessions: 0,
                  bestFocusStreak: 0,
                  currentFocusStreak: 0,
                  bestCleanFocusStreak: 0,
                  consecutiveWeeksUnder10hDistracting: 0,
                  activeDaysLast30: 0,
                  totalXp: 0,
                  hasUsagePermission: false,
                );
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: r.isCurrentUser
                          ? accent
                          : (isDark
                              ? AppColors.darkBorder
                              : AppColors.lightBorder),
                      width: r.isCurrentUser ? 1.5 : 1.0,
                    ),
                  ),
                  child: ListTile(
                    leading: SizedBox(
                      width: 34,
                      child: Center(
                        child: Text(
                          '#${r.rank}',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                            color: r.rank <= 3 ? _medalColor(r.rank) : muted,
                          ),
                        ),
                      ),
                    ),
                    title: Text(
                      r.isCurrentUser
                          ? '${r.displayName} (You)'
                          : r.displayName,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(
                      '${eval.currentRank.name} · Top ${r.topPercentile.toStringAsFixed(0)}%',
                      style: TextStyle(fontSize: 11.5, color: muted),
                    ),
                    trailing: Text(
                      state.formatDurationCompact(r.totalFocusSeconds),
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: r.isCurrentUser ? accent : null,
                      ),
                    ),
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}

class _PodiumTile extends StatelessWidget {
  final LeaderboardRow row;
  final Color color;
  final double height;
  final AppState state;

  const _PodiumTile({
    required this.row,
    required this.color,
    required this.height,
    required this.state,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withAlpha(32),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withAlpha(140)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '#${row.rank}',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 16,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            row.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
          ),
          const SizedBox(height: 2),
          Text(
            state.formatDurationCompact(row.totalFocusSeconds),
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
