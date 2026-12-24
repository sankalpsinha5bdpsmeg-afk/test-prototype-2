import 'package:flutter/material.dart';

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

class DayStudyStats {
  final String dateKey;
  final String dayLetter;
  final int dayNumber;
  final double focusHours;
  final double totalScreenHours;
  final double nonFocusScreenHours; // Total screen time - Focus time (>= 0)
  final double distractingHours;
  final int completedSessions;

  const DayStudyStats({
    required this.dateKey,
    required this.dayLetter,
    required this.dayNumber,
    required this.focusHours,
    required this.totalScreenHours,
    required this.nonFocusScreenHours,
    required this.distractingHours,
    required this.completedSessions,
  });
}

class PerformancePoint {
  final String dateKey;
  final String label;
  final double focusHours;
  final double totalScreenHours;
  final double screenHours; // Plotted non-focus screen time = Total - Focus

  const PerformancePoint({
    required this.dateKey,
    required this.label,
    required this.focusHours,
    required this.totalScreenHours,
    required this.screenHours,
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

class UserAccount {
  final String name;
  final String dob; // dd/mm/yy
  final String currentClass;
  final bool isOtherClass;
  final String board; // ICSE, CBSE, OTHER, or '' when skipped
  final String email;
  final String authMethod; // 'email' | 'google'
  final bool emailVerified;
  final String parentEmail;
  final bool isSignedIn;

  const UserAccount({
    this.name = '',
    this.dob = '',
    this.currentClass = '',
    this.isOtherClass = false,
    this.board = '',
    this.email = '',
    this.authMethod = 'email',
    this.emailVerified = false,
    this.parentEmail = '',
    this.isSignedIn = false,
  });

  UserAccount copyWith({
    String? name,
    String? dob,
    String? currentClass,
    bool? isOtherClass,
    String? board,
    String? email,
    String? authMethod,
    bool? emailVerified,
    String? parentEmail,
    bool? isSignedIn,
  }) {
    return UserAccount(
      name: name ?? this.name,
      dob: dob ?? this.dob,
      currentClass: currentClass ?? this.currentClass,
      isOtherClass: isOtherClass ?? this.isOtherClass,
      board: board ?? this.board,
      email: email ?? this.email,
      authMethod: authMethod ?? this.authMethod,
      emailVerified: emailVerified ?? this.emailVerified,
      parentEmail: parentEmail ?? this.parentEmail,
      isSignedIn: isSignedIn ?? this.isSignedIn,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'dob': dob,
        'currentClass': currentClass,
        'isOtherClass': isOtherClass,
        'board': board,
        'email': email,
        'authMethod': authMethod,
        'emailVerified': emailVerified,
        'parentEmail': parentEmail,
        'isSignedIn': isSignedIn,
      };

  factory UserAccount.fromMap(Map<String, dynamic> m) => UserAccount(
        name: m['name'] as String? ?? '',
        dob: m['dob'] as String? ?? '',
        currentClass: m['currentClass'] as String? ?? '',
        isOtherClass: m['isOtherClass'] as bool? ?? false,
        board: m['board'] as String? ?? '',
        email: m['email'] as String? ?? '',
        authMethod: m['authMethod'] as String? ?? 'email',
        emailVerified: m['emailVerified'] as bool? ?? false,
        parentEmail: m['parentEmail'] as String? ?? '',
        isSignedIn: m['isSignedIn'] as bool? ?? false,
      );
}

class SwordRank {
  final int level;
  final String name;
  final String material;
  final String tagline;
  final String requirement;
  final String assetPath;
  final Color color;
  final Color accentColor;
  final int xpThreshold;

  const SwordRank({
    required this.level,
    required this.name,
    required this.material,
    required this.tagline,
    required this.requirement,
    required this.assetPath,
    required this.color,
    required this.accentColor,
    required this.xpThreshold,
  });
}

class RankProgressItem {
  final SwordRank rank;
  final bool unlocked;
  final double progress;
  final String progressText;

  const RankProgressItem({
    required this.rank,
    required this.unlocked,
    required this.progress,
    required this.progressText,
  });
}

class SwordEvaluation {
  final SwordRank currentRank;
  final SwordRank? nextRank;
  final double nextProgress;
  final String nextProgressLabel;
  final int totalXp;
  final List<RankProgressItem> items;

  const SwordEvaluation({
    required this.currentRank,
    required this.nextRank,
    required this.nextProgress,
    required this.nextProgressLabel,
    required this.totalXp,
    required this.items,
  });
}

class InstalledAppEntry {
  final String packageName;
  final String label;

  const InstalledAppEntry({required this.packageName, required this.label});
}

class NativeDayUsage {
  final String dateKey;
  final int totalMs;
  final int distractingMs;

  const NativeDayUsage({
    required this.dateKey,
    required this.totalMs,
    required this.distractingMs,
  });
}
