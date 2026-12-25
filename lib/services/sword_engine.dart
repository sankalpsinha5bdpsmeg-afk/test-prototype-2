import 'package:flutter/material.dart';

class SwordRank {
  final int level;
  final String name;
  final String title;
  final double requiredHours;
  final String perkSummary;
  final Color accent;
  final String assetPath;

  const SwordRank({
    required this.level,
    required this.name,
    required this.title,
    required this.requiredHours,
    required this.perkSummary,
    required this.accent,
    required this.assetPath,
  });
}

class EternalRequirements {
  static const double targetHours = 300.0;
  static const int targetConsistentWeeks = 12;
  static const int targetLowDistractionWeeks = 8;
  static const double maxWeeklyDistractionHours = 9.0;

  final double lifetimeHours;
  final int consistentWeeks;
  final int lowDistractionWeeks;

  const EternalRequirements({
    required this.lifetimeHours,
    required this.consistentWeeks,
    required this.lowDistractionWeeks,
  });

  bool get hoursMet => lifetimeHours >= targetHours;
  bool get weeksMet => consistentWeeks >= targetConsistentWeeks;
  bool get cleanWeeksMet => lowDistractionWeeks >= targetLowDistractionWeeks;
  bool get allMet => hoursMet && weeksMet && cleanWeeksMet;
}

class SwordEvaluation {
  final SwordRank currentRank;
  final SwordRank? nextRank;
  final double progressToNext;
  final double totalFocusHours;
  final int totalXp;
  final EternalRequirements eternal;

  const SwordEvaluation({
    required this.currentRank,
    required this.nextRank,
    required this.progressToNext,
    required this.totalFocusHours,
    required this.totalXp,
    required this.eternal,
  });
}

class SwordEngine {
  SwordEngine._();

  static const List<SwordRank> ranks = [
    SwordRank(
      level: 1,
      name: 'Initiate',
      title: 'Carved Timber',
      requiredHours: 0,
      perkSummary: 'First swing against distraction.',
      accent: Color(0xFFC48E55),
      assetPath: 'assets/images/01_initiate.png',
    ),
    SwordRank(
      level: 2,
      name: 'Apprentice',
      title: 'Engraved Bronze',
      requiredHours: 2,
      perkSummary: '2+ hours logged with steady intent.',
      accent: Color(0xFFCD7F45),
      assetPath: 'assets/images/02_apprentice.png',
    ),
    SwordRank(
      level: 3,
      name: 'Disciplined',
      title: 'Tempered Steel',
      requiredHours: 8,
      perkSummary: '8+ hours building daily rhythm.',
      accent: Color(0xFF7E9EC2),
      assetPath: 'assets/images/03_disciplined.png',
    ),
    SwordRank(
      level: 4,
      name: 'Guardian',
      title: 'Winged Aegis',
      requiredHours: 20,
      perkSummary: '20+ hours guarding your attention.',
      accent: Color(0xFFEBB94E),
      assetPath: 'assets/images/04_guardian.png',
    ),
    SwordRank(
      level: 5,
      name: 'Vanguard',
      title: 'Emerald Edge',
      requiredHours: 45,
      perkSummary: '45+ hours forged in deep blocks.',
      accent: Color(0xFF2CC97A),
      assetPath: 'assets/images/05_vanguard.png',
    ),
    SwordRank(
      level: 6,
      name: 'Elite',
      title: 'Frost Crystal',
      requiredHours: 80,
      perkSummary: '80+ hours of sharp consistency.',
      accent: Color(0xFF4FB8F5),
      assetPath: 'assets/images/06_elite.png',
    ),
    SwordRank(
      level: 7,
      name: 'Ascendant',
      title: 'Amethyst Eye',
      requiredHours: 120,
      perkSummary: '120+ hours mastering deep focus.',
      accent: Color(0xFFA85CF9),
      assetPath: 'assets/images/07_ascendant.png',
    ),
    SwordRank(
      level: 8,
      name: 'Paragon',
      title: 'Crimson Flame',
      requiredHours: 175,
      perkSummary: '175+ hours dominating screen time.',
      accent: Color(0xFFE44840),
      assetPath: 'assets/images/08_paragon.png',
    ),
    SwordRank(
      level: 9,
      name: 'Transcendent',
      title: 'Astral Crescent',
      requiredHours: 235,
      perkSummary: '235+ hours of cosmic discipline.',
      accent: Color(0xFF6D8EFF),
      assetPath: 'assets/images/09_transcendent.png',
    ),
    SwordRank(
      level: 10,
      name: 'Eternal',
      title: 'Lionheart Excalibur',
      requiredHours: 300,
      perkSummary: '300h + 12 consistent weeks + 8 weeks under 9h distracting.',
      accent: Color(0xFFF5D261),
      assetPath: 'assets/images/10_eternal.png',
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
    required int consistentStudyWeeks,
    required int weeksUnder9hDistracting,
    required int totalXp,
  }) {
    final eternal = EternalRequirements(
      lifetimeHours: totalFocusHours,
      consistentWeeks: consistentStudyWeeks,
      lowDistractionWeeks: weeksUnder9hDistracting,
    );

    int idx = 0;
    for (int i = 0; i < ranks.length; i++) {
      if (i == 9) {
        if (eternal.allMet) idx = 9;
      } else if (totalFocusHours >= ranks[i].requiredHours) {
        idx = i;
      } else {
        break;
      }
    }

    final current = ranks[idx];
    final next = idx + 1 < ranks.length ? ranks[idx + 1] : null;
    double progress = 1.0;
    if (next != null) {
      if (next.level == 10) {
        final hP = (totalFocusHours / EternalRequirements.targetHours)
            .clamp(0.0, 1.0)
            .toDouble();
        final wP = (consistentStudyWeeks /
                EternalRequirements.targetConsistentWeeks)
            .clamp(0.0, 1.0)
            .toDouble();
        final dP = (weeksUnder9hDistracting /
                EternalRequirements.targetLowDistractionWeeks)
            .clamp(0.0, 1.0)
            .toDouble();
        progress = (hP + wP + dP) / 3.0;
      } else {
        final span = next.requiredHours - current.requiredHours;
        progress = span <= 0
            ? 1.0
            : ((totalFocusHours - current.requiredHours) / span)
                .clamp(0.0, 1.0)
                .toDouble();
      }
    }

    return SwordEvaluation(
      currentRank: current,
      nextRank: next,
      progressToNext: progress,
      totalFocusHours: totalFocusHours,
      totalXp: totalXp,
      eternal: eternal,
    );
  }
}
