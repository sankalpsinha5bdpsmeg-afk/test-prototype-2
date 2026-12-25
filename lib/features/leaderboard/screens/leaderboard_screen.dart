import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/models/study_models.dart';
import 'package:riodart/services/app_state.dart';
import 'package:riodart/services/sword_engine.dart';
import 'package:riodart/widgets/ad_widgets.dart';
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

  SwordRank _swordForSeconds(int secs) => SwordEngine.evaluate(
        totalFocusHours: secs / 3600.0,
        consistentStudyWeeks: 0,
        weeksUnder9hDistracting: 0,
        totalXp: 0,
      ).currentRank;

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
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 148),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Rankings',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.6,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: state.refreshLeaderboard,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            const SizedBox(height: 10),

            if (me != null) ...[
              Container(
                padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
                decoration: BoxDecoration(
                  color: accent.withAlpha(isDark ? 36 : 24),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'YOUR POSITION',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.0,
                              color: accent,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                '#${me.rank}',
                                style: TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w900,
                                  color: accent,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                state
                                    .formatDurationCompact(me.totalFocusSeconds),
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Top ${me.topPercentile.toStringAsFixed(0)}%',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Enlarged diagonal rotating sword strictly for the current user
                    SwordEmblem(
                      rank: state.swordEvaluation.currentRank,
                      size: 86,
                      animate: false,
                      continuousSpin: true,
                      scale: 1.48,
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
                    'No rankings available yet. Complete a focus session to claim your spot!',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: muted),
                  ),
                ),
              )
            else ...[
              ...rows.map((r) {
                final sword = _swordForSeconds(r.totalFocusSeconds);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(12, 6, 10, 6),
                    decoration: BoxDecoration(
                      color: r.isCurrentUser
                          ? accent.withAlpha(isDark ? 36 : 22)
                          : (isDark
                              ? AppColors.darkSurface
                              : AppColors.lightSurface),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 34,
                          child: Text(
                            '#${r.rank}',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 14.5,
                              color: r.rank <= 3 ? _medalColor(r.rank) : muted,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            r.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: r.isCurrentUser
                                  ? FontWeight.w900
                                  : FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          state.formatDurationCompact(r.totalFocusSeconds),
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.4,
                            color: r.isCurrentUser ? accent : null,
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Rotating sword ONLY for the signed-in user
                        SwordEmblem(
                          rank: sword,
                          size: 44,
                          animate: false,
                          continuousSpin: r.isCurrentUser,
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
            const SizedBox(height: 12),
            const RiodartBannerAd(),
          ],
        ),
      ),
    );
  }
}
