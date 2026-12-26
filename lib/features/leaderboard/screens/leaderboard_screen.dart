import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/services/app_state.dart';
import 'package:riodart/services/sword_engine.dart';
import 'package:riodart/widgets/ad_widgets.dart';
import 'package:riodart/widgets/sword_emblem.dart';

class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final rows = state.leaderboard;
    final meIdx = rows.indexWhere((r) => r.isCurrentUser);
    final me = meIdx != -1 ? rows[meIdx] : null;
    final double? myTopPct = me != null && rows.isNotEmpty
        ? ((me.rank / rows.length) * 100.0).clamp(1.0, 100.0)
        : state.selectedDayTopPercentile;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: state.refreshLeaderboard,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 152),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Daily Rankings',
                        style: TextStyle(
                          fontSize: 31,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.9,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Today’s focus time · Resets daily at 12:00 AM IST',
                        style: TextStyle(fontSize: 12.5, color: Colors.grey),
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
            const SizedBox(height: 14),
            if (me != null || myTopPct != null)
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.gold.withAlpha(isDark ? 34 : 24),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.gold.withAlpha(90)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.emoji_events_rounded,
                      color: AppColors.gold,
                      size: 28,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            myTopPct != null
                                ? "You're in the top ${myTopPct % 1 == 0 ? myTopPct.toInt() : myTopPct.toStringAsFixed(1)}% today"
                                : 'Daily Rank #${me?.rank ?? '-'}',
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            me != null
                                ? 'Rank #${me.rank} · ${state.formatDurationCompact(me.totalFocusSeconds)} focused today'
                                : 'Start a focus session to climb today’s board.',
                            style: TextStyle(fontSize: 12.5, color: muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (state.isLeaderboardLoading && rows.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (state.leaderboardError != null && rows.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Text(
                        state.leaderboardError!,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: muted),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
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
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'No daily focus sessions logged yet today. Start a focus block to claim #1!',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: muted, height: 1.4),
                  ),
                ),
              )
            else
              ...rows.map((r) {
                final rankEval = SwordEngine.evaluate(
                  totalFocusHours: r.totalFocusSeconds / 3600.0,
                  consistentStudyWeeks: 0,
                  weeksUnder9hDistracting: 0,
                  totalXp: 0,
                );
                final isTop3 = r.rank <= 3;
                final rankColor = r.rank == 1
                    ? AppColors.gold
                    : r.rank == 2
                        ? const Color(0xFFB8C4CA)
                        : r.rank == 3
                            ? const Color(0xFFCD7F32)
                            : accent;

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: r.isCurrentUser
                        ? accent.withAlpha(isDark ? 34 : 24)
                        : surface,
                    borderRadius: BorderRadius.circular(18),
                    border: r.isCurrentUser
                        ? Border.all(color: accent.withAlpha(110))
                        : null,
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 34,
                        child: Text(
                          '#${r.rank}',
                          style: TextStyle(
                            fontSize: isTop3 ? 16 : 14,
                            fontWeight: FontWeight.w900,
                            color: rankColor,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              r.isCurrentUser
                                  ? '${r.displayName} (You)'
                                  : r.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: r.isCurrentUser
                                    ? FontWeight.w900
                                    : FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Today’s focus',
                              style: TextStyle(fontSize: 11, color: muted),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        state.formatDurationCompact(r.totalFocusSeconds),
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w900,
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
            const SizedBox(height: 14),
            const RiodartBannerAd(),
          ],
        ),
      ),
    );
  }
}
