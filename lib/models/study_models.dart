class DayStudyStats {
  final String dayLetter;
  final int dayNumber;
  final double focusHours;
  final double screenHours;
  final int completedSessions;
  final int topPercentile;

  const DayStudyStats({
    required this.dayLetter,
    required this.dayNumber,
    required this.focusHours,
    required this.screenHours,
    required this.completedSessions,
    required this.topPercentile,
  });
}

class PerformancePoint {
  final String label;
  final double focusHours;
  final double screenHours;

  const PerformancePoint({
    required this.label,
    required this.focusHours,
    required this.screenHours,
  });
}

class StudyTask {
  final String id;
  final String title;
  bool isCompleted;

  StudyTask({
    required this.id,
    required this.title,
    this.isCompleted = false,
  });
}

class DashboardSettings {
  final bool showStatsBanner;
  final bool showWeeklyOverview;
  final bool showExtraInfo;
  final bool showAdSpace;
  final bool enableSystemOverlay;

  const DashboardSettings({
    this.showStatsBanner = true,
    this.showWeeklyOverview = true,
    this.showExtraInfo = true,
    this.showAdSpace = true,
    this.enableSystemOverlay = true,
  });

  DashboardSettings copyWith({
    bool? showStatsBanner,
    bool? showWeeklyOverview,
    bool? showExtraInfo,
    bool? showAdSpace,
    bool? enableSystemOverlay,
  }) {
    return DashboardSettings(
      showStatsBanner: showStatsBanner ?? this.showStatsBanner,
      showWeeklyOverview: showWeeklyOverview ?? this.showWeeklyOverview,
      showExtraInfo: showExtraInfo ?? this.showExtraInfo,
      showAdSpace: showAdSpace ?? this.showAdSpace,
      enableSystemOverlay: enableSystemOverlay ?? this.enableSystemOverlay,
    );
  }
}

class LeaderboardEntry {
  final String name;
  final String studyTime;
  final int topPercentile;
  final bool isCurrentUser;

  const LeaderboardEntry({
    required this.name,
    required this.studyTime,
    required this.topPercentile,
    this.isCurrentUser = false,
  });
}
