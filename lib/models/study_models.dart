enum AppThemePreference { system, dark, light }

class UserAccount {
  final String userId;
  final String email;
  final String displayName;
  final String dob;
  final int birthYear;
  final String currentClass;
  final String board;
  final String parentEmail;
  final bool showOnLeaderboard;
  final bool isSignedIn;
  final bool isGoogleAuth;

  const UserAccount({
    this.userId = '',
    this.email = '',
    this.displayName = '',
    this.dob = '',
    this.birthYear = 0,
    this.currentClass = '',
    this.board = '',
    this.parentEmail = '',
    this.showOnLeaderboard = true,
    this.isSignedIn = false,
    this.isGoogleAuth = false,
  });

  UserAccount copyWith({
    String? userId,
    String? email,
    String? displayName,
    String? dob,
    int? birthYear,
    String? currentClass,
    String? board,
    String? parentEmail,
    bool? showOnLeaderboard,
    bool? isSignedIn,
    bool? isGoogleAuth,
  }) {
    return UserAccount(
      userId: userId ?? this.userId,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      dob: dob ?? this.dob,
      birthYear: birthYear ?? this.birthYear,
      currentClass: currentClass ?? this.currentClass,
      board: board ?? this.board,
      parentEmail: parentEmail ?? this.parentEmail,
      showOnLeaderboard: showOnLeaderboard ?? this.showOnLeaderboard,
      isSignedIn: isSignedIn ?? this.isSignedIn,
      isGoogleAuth: isGoogleAuth ?? this.isGoogleAuth,
    );
  }

  Map<String, dynamic> toMap() => {
        'userId': userId,
        'email': email,
        'displayName': displayName,
        'dob': dob,
        'birthYear': birthYear,
        'currentClass': currentClass,
        'board': board,
        'parentEmail': parentEmail,
        'showOnLeaderboard': showOnLeaderboard,
        'isSignedIn': isSignedIn,
        'isGoogleAuth': isGoogleAuth,
      };

  factory UserAccount.fromMap(Map<String, dynamic> m) => UserAccount(
        userId: m['userId'] as String? ?? '',
        email: m['email'] as String? ?? '',
        displayName: m['displayName'] as String? ?? '',
        dob: m['dob'] as String? ?? '',
        birthYear: (m['birthYear'] as num?)?.toInt() ?? 0,
        currentClass: m['currentClass'] as String? ?? '',
        board: m['board'] as String? ?? '',
        parentEmail: m['parentEmail'] as String? ?? '',
        showOnLeaderboard: m['showOnLeaderboard'] as bool? ?? true,
        isSignedIn: m['isSignedIn'] as bool? ?? false,
        isGoogleAuth: m['isGoogleAuth'] as bool? ?? false,
      );
}

class DashboardSettings {
  final bool showStatsBanner;
  final bool showWeeklyOverview;
  final bool showExtraInfo;
  final bool enableSystemOverlay;

  const DashboardSettings({
    this.showStatsBanner = true,
    this.showWeeklyOverview = true,
    this.showExtraInfo = true,
    this.enableSystemOverlay = true,
  });

  DashboardSettings copyWith({
    bool? showStatsBanner,
    bool? showWeeklyOverview,
    bool? showExtraInfo,
    bool? enableSystemOverlay,
  }) {
    return DashboardSettings(
      showStatsBanner: showStatsBanner ?? this.showStatsBanner,
      showWeeklyOverview: showWeeklyOverview ?? this.showWeeklyOverview,
      showExtraInfo: showExtraInfo ?? this.showExtraInfo,
      enableSystemOverlay: enableSystemOverlay ?? this.enableSystemOverlay,
    );
  }
}

class DayStudyStats {
  final String dateKey;
  final String dayLetter;
  final int dayNumber;
  final double focusHours;
  final double totalScreenHours;
  final double nonFocusScreenHours;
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
  final double screenHours;

  const PerformancePoint({
    required this.dateKey,
    required this.label,
    required this.focusHours,
    required this.totalScreenHours,
    required this.screenHours,
  });
}

class InstalledAppEntry {
  final String packageName;
  final String label;

  const InstalledAppEntry({required this.packageName, required this.label});
}

class DailyUsageNative {
  final String dateKey;
  final int totalMs;
  final int distractingMs;

  const DailyUsageNative({
    required this.dateKey,
    required this.totalMs,
    required this.distractingMs,
  });
}

class StudyTask {
  final String id;
  final String title;
  bool isCompleted;

  StudyTask({required this.id, required this.title, this.isCompleted = false});
}

class FocusSessionEntry {
  final String id;
  final String userId;
  final DateTime startedAtUtc;
  final int durationSeconds;
  final bool completed;
  final bool synced;

  const FocusSessionEntry({
    required this.id,
    required this.userId,
    required this.startedAtUtc,
    required this.durationSeconds,
    required this.completed,
    this.synced = false,
  });

  DateTime get endedAtUtc =>
      startedAtUtc.add(Duration(seconds: durationSeconds));

  FocusSessionEntry copyWith({bool? synced}) => FocusSessionEntry(
        id: id,
        userId: userId,
        startedAtUtc: startedAtUtc,
        durationSeconds: durationSeconds,
        completed: completed,
        synced: synced ?? this.synced,
      );

  Map<String, dynamic> toLocalMap() => {
        'id': id,
        'userId': userId,
        'startedAtUtc': startedAtUtc.toUtc().toIso8601String(),
        'durationSeconds': durationSeconds,
        'completed': completed,
        'synced': synced,
      };

  Map<String, dynamic> toSupabaseMap() => {
        'id': id,
        'user_id': userId,
        'started_at': startedAtUtc.toUtc().toIso8601String(),
        'duration_seconds': durationSeconds.clamp(1, 14400),
        'completed': completed,
      };

  factory FocusSessionEntry.fromLocalMap(Map<String, dynamic> m) =>
      FocusSessionEntry(
        id: m['id'] as String? ?? '',
        userId: m['userId'] as String? ?? '',
        startedAtUtc: DateTime.tryParse(m['startedAtUtc'] as String? ?? '')
                ?.toUtc() ??
            DateTime.now().toUtc(),
        durationSeconds: (m['durationSeconds'] as num?)?.toInt() ?? 1,
        completed: m['completed'] as bool? ?? false,
        synced: m['synced'] as bool? ?? false,
      );
}

class LeaderboardRow {
  final int rank;
  final String displayName;
  final int totalFocusSeconds;
  final double topPercentile;
  final bool isCurrentUser;

  const LeaderboardRow({
    required this.rank,
    required this.displayName,
    required this.totalFocusSeconds,
    required this.topPercentile,
    required this.isCurrentUser,
  });

  factory LeaderboardRow.fromMap(Map<String, dynamic> m) => LeaderboardRow(
        rank: (m['rank'] as num?)?.toInt() ?? 0,
        displayName: (m['display_name'] as String?)?.trim().isNotEmpty == true
            ? (m['display_name'] as String).trim()
            : 'Scholar',
        totalFocusSeconds: (m['total_focus_seconds'] as num?)?.toInt() ?? 0,
        topPercentile: (m['top_percentile'] as num?)?.toDouble() ?? 100.0,
        isCurrentUser: m['is_current_user'] as bool? ?? false,
      );
}
