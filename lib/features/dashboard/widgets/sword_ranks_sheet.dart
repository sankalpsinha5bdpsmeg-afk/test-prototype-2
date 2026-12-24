import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/core/widgets/riodart_logo.dart';
import 'package:riodart/services/app_state.dart';
import 'package:riodart/services/sword_engine.dart';

void showSwordRanksSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _SwordRanksSheetContent(),
  );
}

class _SwordRanksSheetContent extends StatelessWidget {
  const _SwordRanksSheetContent();

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final eval = state.swordEvaluation;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final card = isDark ? AppColors.darkCard : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.84,
      minChildSize: 0.55,
      maxChildSize: 0.94,
      builder: (ctx, scrollCtrl) {
        return ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
          children: [
            // Current Rank Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: eval.currentRank.color.withAlpha(110)),
              ),
              child: Row(
                children: [
                  SwordBadge(rank: eval.currentRank, size: 58),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Rank ${eval.currentRank.level} ·${eval.currentRank.material}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                            color: eval.currentRank.accentColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          eval.currentRank.name,
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          eval.currentRank.tagline,
                          style: TextStyle(fontSize: 12.5, color: muted),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: accent.withAlpha(24),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '${eval.totalXp} XP',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: accent,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            if (!state.hasUsagePermission) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.amber.withAlpha(22),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.amber.withAlpha(90)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.insights_rounded,
                        size: 20, color: AppColors.amber),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Usage Access is needed to verify Guardian (Rank 4) and Paragon (Rank 8).',
                        style: TextStyle(fontSize: 12, color: muted),
                      ),
                    ),
                    TextButton(
                      onPressed: state.requestUsageAccess,
                      child: const Text('Enable'),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 16),
            const Text(
              'XP Rules (Consistency Reward)',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: border),
              ),
              child: const Wrap(
                spacing: 14,
                runSpacing: 8,
                children: [
                  _XpChip('Session done', '+${SwordEngine.xpPerSession} XP'),
                  _XpChip('Daily goal', '+${SwordEngine.xpDailyGoalMet} XP'),
                  _XpChip('3 sessions/day',
                      '+${SwordEngine.xpThreeSessionsBonus} XP'),
                  _XpChip('7-day streak',
                      '+${SwordEngine.xpSevenDayMilestone} XP'),
                  _XpChip('30-day streak',
                      '+${SwordEngine.xpThirtyDayMilestone} XP'),
                ],
              ),
            ),

            const SizedBox(height: 18),
            const Text(
              'All 10 Ranks',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),

            ...eval.items.map((item) {
              final r = item.rank;
              final isCurrent = r.level == eval.currentRank.level;
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: isCurrent ? r.color.withAlpha(24) : card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isCurrent
                        ? r.color.withAlpha(150)
                        : (item.unlocked ? r.color.withAlpha(80) : border),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Opacity(
                      opacity: item.unlocked || isCurrent ? 1.0 : 0.55,
                      child: SwordBadge(rank: r, size: 48),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${r.level}.${r.name}',
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Text(
                                item.unlocked ? 'UNLOCKED' : r.material,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                  color: item.unlocked ? accent : muted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            r.requirement,
                            style: TextStyle(fontSize: 12, color: muted),
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: Container(
                              height: 5,
                              color: (isDark ? Colors.white : Colors.black)
                                  .withAlpha(20),
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: item.progress,
                                child: Container(color: r.color),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item.progressText,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: item.unlocked ? accent : muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        );
      },
    );
  }
}

class _XpChip extends StatelessWidget {
  final String label;
  final String value;

  const _XpChip(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label ',
          style: TextStyle(
            fontSize: 11.5,
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.lightTextSecondary,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: isDark ? AppColors.darkMint : AppColors.lightTeal,
          ),
        ),
      ],
    );
  }
}
