import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/core/widgets/riodart_logo.dart';
import 'package:riodart/features/dashboard/widgets/sword_ranks_sheet.dart';
import 'package:riodart/services/app_state.dart';

class StudyStatsBanner extends StatelessWidget {
  const StudyStatsBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final eval = state.swordEvaluation;
    final rank = eval.currentRank;
    final next = eval.nextRank;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final primaryText = isDark ? AppColors.darkMint : AppColors.lightNavy;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => showSwordRanksSheet(context),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.end,
                        spacing: 8,
                        children: [
                          Text(
                            state.formattedTotalStudyTime,
                            style: TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -1.0,
                              height: 1.05,
                              color: primaryText,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              'focused',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${rank.name} · Lvl ${rank.level} ·${eval.totalXp} XP',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isDark ? rank.accentColor : rank.color,
                        ),
                      ),
                    ],
                  ),
                ),
                SwordBadge(rank: rank, size: 52),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: Container(
                      height: 7,
                      color: isDark ? AppColors.darkCard : AppColors.lightCard,
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: eval.nextProgress,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                rank.color,
                                next?.accentColor ?? AppColors.progressEnd,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  next != null ? 'Lvl ${next.level}' : 'MAX',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: primaryText,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                if (next != null) ...[
                  Expanded(
                    child: Text(
                      'Next: ${next.name} ·${eval.nextProgressLabel}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: muted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  SwordBadge(rank: next, size: 18),
                ] else ...[
                  Expanded(
                    child: Text(
                      'Maximum rank achieved · ${state.currentStreak}d streak',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: muted,
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded, size: 16, color: muted),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
