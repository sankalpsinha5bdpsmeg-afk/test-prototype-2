import 'package:flutter/material.dart';
import 'package:riodart/models/study_models.dart';

class SwordEngine {
  static const List<SwordRank> ranks = [
    SwordRank(
      level: 1,
      name: 'Initiate',
      material: 'Wood',
      tagline: 'The beginning of the journey.',
      requirement: 'Starting rank',
      assetPath: 'assets/images/sword_01_initiate.png',
      color: Color(0xFFB58656),
      accentColor: Color(0xFFE0BA8C),
      xpThreshold: 0,
    ),
    SwordRank(
      level: 2,
      name: 'Apprentice',
      material: 'Bronze',
      tagline: 'Learning to build a routine.',
      requirement: '2 focus sessions on each of 2 separate days',
      assetPath: 'assets/images/sword_02_apprentice.png',
      color: Color(0xFFB86B43),
      accentColor: Color(0xFFE5A274),
      xpThreshold: 100,
    ),
    SwordRank(
      level: 3,
      name: 'Disciplined',
      material: 'Steel',
      tagline: 'Showing up consistently.',
      requirement: 'Focus every day for 7 consecutive days',
      assetPath: 'assets/images/sword_03_disciplined.png',
      color: Color(0xFF9FB0BF),
      accentColor: Color(0xFFDCE6F0),
      xpThreshold: 300,
    ),
    SwordRank(
      level: 4,
      name: 'Guardian',
      material: 'Gold',
      tagline: 'Taking control of distractions.',
      requirement: '7 consecutive days with no blocked apps opened in focus',
      assetPath: 'assets/images/sword_04_guardian.png',
      color: Color(0xFFD6A83A),
      accentColor: Color(0xFFF6D97C),
      xpThreshold: 650,
    ),
    SwordRank(
      level: 5,
      name: 'Vanguard',
      material: 'Emerald',
      tagline: 'Developing deep-focus habits.',
      requirement: '30 total focused hours',
      assetPath: 'assets/images/sword_05_vanguard.png',
      color: Color(0xFF39A97B),
      accentColor: Color(0xFF8BE2BC),
      xpThreshold: 1100,
    ),
    SwordRank(
      level: 6,
      name: 'Elite',
      material: 'Azure Crystal',
      tagline: 'Consistency becomes natural.',
      requirement: '60 total focused hours',
      assetPath: 'assets/images/sword_06_elite.png',
      color: Color(0xFF4298D6),
      accentColor: Color(0xFF9BD4FA),
      xpThreshold: 1800,
    ),
    SwordRank(
      level: 7,
      name: 'Ascendant',
      material: 'Amethyst',
      tagline: 'Developing sustained concentration.',
      requirement: '120 total focused hours',
      assetPath: 'assets/images/sword_07_ascendant.png',
      color: Color(0xFF8E63C9),
      accentColor: Color(0xFFCBB0F5),
      xpThreshold: 2800,
    ),
    SwordRank(
      level: 8,
      name: 'Paragon',
      material: 'Crimson',
      tagline: 'Strong focus habits over time.',
      requirement: 'Under 10h distracting-app use/week for 4 consecutive weeks',
      assetPath: 'assets/images/sword_08_paragon.png',
      color: Color(0xFFC7464B),
      accentColor: Color(0xFFF28B8F),
      xpThreshold: 4200,
    ),
    SwordRank(
      level: 9,
      name: 'Transcendent',
      material: 'Cosmic',
      tagline: 'A highly developed study routine.',
      requirement: '200 total focused hours',
      assetPath: 'assets/images/sword_09_transcendent.png',
      color: Color(0xFF5674B8),
      accentColor: Color(0xFFD5E2FF),
      xpThreshold: 6000,
    ),
    SwordRank(
      level: 10,
      name: 'Eternal',
      material: 'Radiant Gold',
      tagline: 'Mastery of one\'s own focus.',
      requirement: '300 focused hours + 21/30 active days & 7-day streak',
      assetPath: 'assets/images/sword_10_eternal.png',
      color: Color(0xFFE0B85A),
      accentColor: Color(0xFF9BD4F0),
      xpThreshold: 9000,
    ),
  ];

  // XP balancing rules
  static const int xpPerSession = 10;
  static const int xpDailyGoalMet = 25;
  static const int xpThreeSessionsBonus = 15;
  static const int xpSevenDayMilestone = 50;
  static const int xpThirtyDayMilestone = 150;

  static int computeXp({
    required int totalCompletedSessions,
    required int dailyGoalsMetCount,
    required int threeSessionBonusDays,
    required int sevenDayMilestones,
    required int thirtyDayMilestones,
  }) {
    return (totalCompletedSessions * xpPerSession) +
        (dailyGoalsMetCount * xpDailyGoalMet) +
        (threeSessionBonusDays * xpThreeSessionsBonus) +
        (sevenDayMilestones * xpSevenDayMilestone) +
        (thirtyDayMilestones * xpThirtyDayMilestone);
  }

  static SwordEvaluation evaluate({
    required double totalFocusHours,
    required int daysWithTwoPlusSessions,
    required int bestFocusStreak,
    required int currentFocusStreak,
    required int bestCleanFocusStreak,
    required int consecutiveWeeksUnder10hDistracting,
    required int activeDaysLast30,
    required int totalXp,
    required bool hasUsagePermission,
  }) {
    final items = <RankProgressItem>[];
    int highestSequential = 0;
    bool sequenceOpen = true;

    for (final rank in ranks) {
      bool met = false;
      double prog = 0.0;
      String label = '';

      switch (rank.level) {
        case 1:
          met = true;
          prog = 1.0;
          label = 'Unlocked';
          break;
        case 2:
          met = daysWithTwoPlusSessions >= 2;
          prog = (daysWithTwoPlusSessions / 2.0).clamp(0.0, 1.0);
          label = '$daysWithTwoPlusSessions / 2 days (2+ sessions each)';
          break;
        case 3:
          met = bestFocusStreak >= 7;
          prog = (bestFocusStreak / 7.0).clamp(0.0, 1.0);
          label = '$bestFocusStreak / 7 consecutive days';
          break;
        case 4:
          met = bestCleanFocusStreak >= 7;
          prog = (bestCleanFocusStreak / 7.0).clamp(0.0, 1.0);
          label = hasUsagePermission
              ? '$bestCleanFocusStreak / 7 clean focus days'
              : 'Enable Usage Access • $bestCleanFocusStreak / 7 days';
          break;
        case 5:
          met = totalFocusHours >= 30.0;
          prog = (totalFocusHours / 30.0).clamp(0.0, 1.0);
          label = '${totalFocusHours.toStringAsFixed(1)} / 30.0 hrs';
          break;
        case 6:
          met = totalFocusHours >= 60.0;
          prog = (totalFocusHours / 60.0).clamp(0.0, 1.0);
          label = '${totalFocusHours.toStringAsFixed(1)} / 60.0 hrs';
          break;
        case 7:
          met = totalFocusHours >= 120.0;
          prog = (totalFocusHours / 120.0).clamp(0.0, 1.0);
          label = '${totalFocusHours.toStringAsFixed(1)} / 120.0 hrs';
          break;
        case 8:
          met = hasUsagePermission && consecutiveWeeksUnder10hDistracting >= 4;
          prog = hasUsagePermission
              ? (consecutiveWeeksUnder10hDistracting / 4.0).clamp(0.0, 1.0)
              : 0.0;
          label = hasUsagePermission
              ? '$consecutiveWeeksUnder10hDistracting / 4 weeks <10h'
              : 'Enable Usage Access to track';
          break;
        case 9:
          met = totalFocusHours >= 200.0;
          prog = (totalFocusHours / 200.0).clamp(0.0, 1.0);
          label = '${totalFocusHours.toStringAsFixed(1)} / 200.0 hrs';
          break;
        case 10:
          final hProg = (totalFocusHours / 300.0).clamp(0.0, 1.0);
          final cProg = (activeDaysLast30 / 21.0).clamp(0.0, 1.0);
          final sProg = (currentFocusStreak / 7.0).clamp(0.0, 1.0);
          met = totalFocusHours >= 300.0 &&
              activeDaysLast30 >= 21 &&
              currentFocusStreak >= 7;
          prog = (hProg * 0.6 + cProg * 0.25 + sProg * 0.15).clamp(0.0, 1.0);
          label =
              '${totalFocusHours.toStringAsFixed(1)}/300h • $activeDaysLast30/21d';
          break;
      }

      if (sequenceOpen && met) {
        highestSequential = rank.level - 1;
      } else if (!met) {
        sequenceOpen = false;
      }

      items.add(RankProgressItem(
        rank: rank,
        unlocked: rank.level - 1 <= highestSequential && met,
        progress: prog,
        progressText: label,
      ));
    }

    final current = ranks[highestSequential];
    final nextIdx = highestSequential + 1;
    final next = nextIdx < ranks.length ? ranks[nextIdx] : null;
    final nextItem = next != null ? items[nextIdx] : null;

    return SwordEvaluation(
      currentRank: current,
      nextRank: next,
      nextProgress: nextItem?.progress ?? 1.0,
      nextProgressLabel: nextItem?.progressText ?? 'Maximum rank achieved',
      totalXp: totalXp,
      items: items,
    );
  }
}
