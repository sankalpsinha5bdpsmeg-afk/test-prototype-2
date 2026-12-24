import 'package:flutter/material.dart';

class SwordRank {
  final int level;
  final String name;
  final String title;
  final double requiredHours;
  final String perkSummary;
  final Color bladeTop;
  final Color bladeBottom;
  final Color accent;
  final String assetPath;

  const SwordRank({
    required this.level,
    required this.name,
    required this.title,
    required this.requiredHours,
    required this.perkSummary,
    required this.bladeTop,
    required this.bladeBottom,
    required this.accent,
    required this.assetPath,
  });
}

class SwordEvaluation {
  final SwordRank currentRank;
  final SwordRank? nextRank;
  final double progressToNext;
  final double totalFocusHours;
  final int totalXp;

  const SwordEvaluation({
    required this.currentRank,
    required this.nextRank,
    required this.progressToNext,
    required this.totalFocusHours,
    required this.totalXp,
  });
}

class SwordEngine {
  SwordEngine._();

  static const List<SwordRank> ranks = [
    SwordRank(
      level: 1,
      name: 'Initiate',
      title: 'Iron Twig',
      requiredHours: 0,
      perkSummary: 'Your first swing against distraction.',
      bladeTop: Color(0xFFB3BCC2),
      bladeBottom: Color(0xFF6B7780),
      accent: Color(0xFF9FB0BA),
      assetPath: 'assets/images/sword_01_initiate.png',
    ),
    SwordRank(
      level: 2,
      name: 'Apprentice',
      title: 'Bronze Blade',
      requiredHours: 2,
      perkSummary: '2+ hours logged with steady intent.',
      bladeTop: Color(0xFFE6A874),
      bladeBottom: Color(0xFF8C532A),
      accent: Color(0xFFD9935B),
      assetPath: 'assets/images/sword_02_apprentice.png',
    ),
    SwordRank(
      level: 3,
      name: 'Vanguard',
      title: 'Tempered Steel',
      requiredHours: 8,
      perkSummary: '8+ hours building daily rhythm.',
      bladeTop: Color(0xFFE4ECF0),
      bladeBottom: Color(0xFF7D909C),
      accent: Color(0xFFBFD4E0),
      assetPath: 'assets/images/sword_03_vanguard.png',
    ),
    SwordRank(
      level: 4,
      name: 'Scholar',
      title: 'Verdant Edge',
      requiredHours: 20,
      perkSummary: '20+ hours of deep study mastery.',
      bladeTop: Color(0xFFC8F0DA),
      bladeBottom: Color(0xFF28856D),
      accent: Color(0xFF7AD9B2),
      assetPath: 'assets/images/sword_04_scholar.png',
    ),
    SwordRank(
      level: 5,
      name: 'Tactician',
      title: 'Cobalt Sabre',
      requiredHours: 45,
      perkSummary: '45+ hours forged in disciplined blocks.',
      bladeTop: Color(0xFF9ED4FF),
      bladeBottom: Color(0xFF25649C),
      accent: Color(0xFF5FB0F5),
      assetPath: 'assets/images/sword_05_tactician.png',
    ),
    SwordRank(
      level: 6,
      name: 'Warden',
      title: 'Amber Greatsword',
      requiredHours: 85,
      perkSummary: '85+ hours defending your attention.',
      bladeTop: Color(0xFFFFE18A),
      bladeBottom: Color(0xFFC87D1D),
      accent: Color(0xFFF5BA45),
      assetPath: 'assets/images/sword_06_warden.png',
    ),
    SwordRank(
      level: 7,
      name: 'Guardian',
      title: 'Crimson Claymore',
      requiredHours: 140,
      perkSummary: '140+ hours with clean focus discipline.',
      bladeTop: Color(0xFFFF9B88),
      bladeBottom: Color(0xFFB13322),
      accent: Color(0xFFE45740),
      assetPath: 'assets/images/sword_07_guardian.png',
    ),
    SwordRank(
      level: 8,
      name: 'Paragon',
      title: 'Obsidian Katana',
      requiredHours: 220,
      perkSummary: '220+ hours dominating screen time.',
      bladeTop: Color(0xFFC3B5FF),
      bladeBottom: Color(0xFF3E2E7A),
      accent: Color(0xFF9A84F5),
      assetPath: 'assets/images/sword_08_paragon.png',
    ),
    SwordRank(
      level: 9,
      name: 'Sovereign',
      title: 'Solar Blade',
      requiredHours: 340,
      perkSummary: '340+ hours of elite consistency.',
      bladeTop: Color(0xFFFFF2B8),
      bladeBottom: Color(0xFFD6991C),
      accent: Color(0xFFF7CE4D),
      assetPath: 'assets/images/sword_09_sovereign.png',
    ),
    SwordRank(
      level: 10,
      name: 'Eternal',
      title: 'Astral Excalibur',
      requiredHours: 500,
      perkSummary: '500+ hours — apex focus legend.',
      bladeTop: Color(0xFFDCFFF4),
      bladeBottom: Color(0xFF32B29C),
      accent: Color(0xFFBFE8D1),
      assetPath: 'assets/images/sword_10_eternal.png',
    ),
  ];

  static int computeXp({
    required int totalCompletedSessions,
    required int dailyGoalsMetCount,
    required int threeSessionBonusDays,
    required int sevenDayMilestones,
    required int thirtyDayMilestones,
  }) {
    return (totalCompletedSessions * 50) +
        (dailyGoalsMetCount * 100) +
        (threeSessionBonusDays * 75) +
        (sevenDayMilestones * 250) +
        (thirtyDayMilestones * 1000);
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
    int idx = 0;
    for (int i = 0; i < ranks.length; i++) {
      if (totalFocusHours >= ranks[i].requiredHours) {
        idx = i;
      } else {
        break;
      }
    }
    final current = ranks[idx];
    final next = idx + 1 < ranks.length ? ranks[idx + 1] : null;
    double progress = 1.0;
    if (next != null) {
      final span = (next.requiredHours - current.requiredHours);
      progress = span <= 0
          ? 1.0
          : ((totalFocusHours - current.requiredHours) / span).clamp(0.0, 1.0);
    }
    return SwordEvaluation(
      currentRank: current,
      nextRank: next,
      progressToNext: progress,
      totalFocusHours: totalFocusHours,
      totalXp: totalXp,
    );
  }
}
