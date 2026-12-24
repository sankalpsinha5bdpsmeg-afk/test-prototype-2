import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/core/widgets/riodart_logo.dart';
import 'package:riodart/services/app_state.dart';

class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final eval = state.swordEvaluation;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final displayName =
        state.account.name.trim().isNotEmpty ? state.account.name.trim() : 'You';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 152),
      children: [
        const Text(
          'Rankings',
          style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: border),
          ),
          child: Column(
            children: [
              Icon(Icons.groups_outlined, size: 42, color: accent),
              const SizedBox(height: 10),
              Text(
                'Leaderboard Pending',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Global rankings activate automatically once more students join RioDart.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: muted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SwordBadge(rank: eval.currentRank, size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          '${eval.currentRank.name} · Level ${eval.currentRank.level}',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: accent),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${eval.totalXp} XP',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: accent,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              _RowStat('Total Focus Time', state.formattedTotalStudyTime, muted),
              const SizedBox(height: 8),
              _RowStat(
                  'Completed Sessions', '${state.totalCompletedSessions}', muted),
              const SizedBox(height: 8),
              _RowStat('Current Streak', '${state.currentStreak} days', muted),
              const SizedBox(height: 8),
              _RowStat('Clean Focus Streak',
                  '${state.violationFreeStreak} days', muted),
            ],
          ),
        ),
      ],
    );
  }
}

class _RowStat extends StatelessWidget {
  final String label;
  final String value;
  final Color muted;

  const _RowStat(this.label, this.value, this.muted);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: 13, color: muted)),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
