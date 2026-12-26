import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/features/blocker/data/blocker_platform.dart';
import 'package:riodart/models/study_models.dart';
import 'package:riodart/services/auth_service.dart';
import 'package:riodart/services/native_bridge.dart';
import 'package:riodart/services/sword_engine.dart';

typedef JsonMap = Map<String, dynamic>;
typedef StringIntMap = Map<String, int>;
typedef StringBoolMap = Map<String, bool>;
typedef StringList = List<String>;
typedef FocusLedgerList = List<FocusSessionEntry>;
typedef ForceExitLedgerList = List<ForceExitEntry>;
typedef TaskList = List<StudyTask>;
typedef LectureList = List<SavedLecture>;
typedef SegmentList = List<PomodoroSegment>;

enum AppDestination { dashboard, idnfls, youtube, leaderboard, settings }

enum TimerOverlayMode { hidden, pill, card, fullscreen }

enum StudyPlanType {
  focusBuilder,
  focusDeveloper,
  focusAchiever,
  commonGround,
}

extension StudyPlanInfo on StudyPlanType {
  static const List<StudyPlanType> startingPlans = [
    StudyPlanType.focusBuilder,
    StudyPlanType.focusDeveloper,
    StudyPlanType.focusAchiever,
  ];

  String get displayName {
    switch (this) {
      case StudyPlanType.focusBuilder:
        return 'Focus Builder';
      case StudyPlanType.focusDeveloper:
        return 'Focus Developer';
      case StudyPlanType.focusAchiever:
        return 'Focus Achiever';
      case StudyPlanType.commonGround:
        return 'Common Ground';
    }
  }

  String get subtitle {
    switch (this) {
      case StudyPlanType.focusBuilder:
        return 'Starting ramp · 20m focus / 5m break';
      case StudyPlanType.focusDeveloper:
        return 'Day 14 milestone · 25m focus / 5m break';
      case StudyPlanType.focusAchiever:
        return 'Day 35 milestone · 40m focus / 10m break';
      case StudyPlanType.commonGround:
        return 'Day 60 common ground · 45m focus / 10m break';
    }
  }

  int get milestoneDays {
    switch (this) {
      case StudyPlanType.focusBuilder:
        return 0;
      case StudyPlanType.focusDeveloper:
        return 14;
      case StudyPlanType.focusAchiever:
        return 35;
      case StudyPlanType.commonGround:
        return 60;
    }
  }

  int get baseStudyMinutes {
    switch (this) {
      case StudyPlanType.focusBuilder:
        return 20;
      case StudyPlanType.focusDeveloper:
        return 25;
      case StudyPlanType.focusAchiever:
        return 40;
      case StudyPlanType.commonGround:
        return 45;
    }
  }

  int get baseBreakMinutes {
    switch (this) {
      case StudyPlanType.focusBuilder:
      case StudyPlanType.focusDeveloper:
        return 5;
      case StudyPlanType.focusAchiever:
      case StudyPlanType.commonGround:
        return 10;
    }
  }
}

class ForceExitEntry {
  final String id;
  final DateTime usedAtUtc;
  final bool synced;

  const ForceExitEntry({
    required this.id,
    required this.usedAtUtc,
    this.synced = false,
  });

  ForceExitEntry copyWith({bool? synced}) => ForceExitEntry(
        id: id,
        usedAtUtc: usedAtUtc,
        synced: synced ?? this.synced,
      );

  JsonMap toLocalMap() => {
        'id': id,
        'usedAtUtc': usedAtUtc.toUtc().toIso8601String(),
        'synced': synced,
      };

  factory ForceExitEntry.fromLocalMap(JsonMap m) => ForceExitEntry(
        id: m['id']?.toString() ?? '',
        usedAtUtc:
            DateTime.tryParse(m['usedAtUtc']?.toString() ?? '')?.toUtc() ??
                DateTime.now().toUtc(),
        synced: m['synced'] as bool? ?? false,
      );
}

class ForceExitAttemptResult {
  final bool allowed;
  final int remaining;
  final bool usedOffline;

  const ForceExitAttemptResult({
    required this.allowed,
    required this.remaining,
    this.usedOffline = false,
  });
}

class PomodoroSegment {
  final bool isBreak;
  final int minutes;

  const PomodoroSegment({required this.isBreak, required this.minutes});

  int get totalSeconds => minutes * 60;

  JsonMap toMap() => {'isBreak': isBreak, 'minutes': minutes};

  factory PomodoroSegment.fromMap(JsonMap m) => PomodoroSegment(
        isBreak: m['isBreak'] as bool? ?? false,
        minutes: (m['minutes'] as num?)?.toInt() ?? 25,
      );
}

class PomodoroPresetOption {
  final int blockCount;
  final int totalMinutes;
  final int focusOnlyMinutes;
  final String formulaLabel;

  const PomodoroPresetOption({
    required this.blockCount,
    required this.totalMinutes,
    required this.focusOnlyMinutes,
    required this.formulaLabel,
  });
}

class SavedLecture {
  final String id;
  final String link;
  final String title;
  final String subject;
  final String thumbnailUrl;
  final String description;
  final int lastPositionSeconds;

  const SavedLecture({
    required this.id,
    required this.link,
    required this.title,
    required this.subject,
    this.thumbnailUrl = '',
    this.description = '',
    this.lastPositionSeconds = 0,
  });

  SavedLecture copyWith({
    String? title,
    String? subject,
    String? thumbnailUrl,
    String? description,
    int? lastPositionSeconds,
  }) =>
      SavedLecture(
        id: id,
        link: link,
        title: title ?? this.title,
        subject: subject ?? this.subject,
        thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
        description: description ?? this.description,
        lastPositionSeconds: lastPositionSeconds ?? this.lastPositionSeconds,
      );
}

class _TransitionCopy {
  final String kind;
  final String title;
  final String body;

  const _TransitionCopy({
    required this.kind,
    required this.title,
    required this.body,
  });
}

class AppState extends ChangeNotifier {
  static const int maxForceExitsPerMonth = 4;
  static const int developerMilestoneDays = 14;
  static const int achieverMilestoneDays = 35;
  static const int commonGroundMilestoneDays = 60;

  /// Common distracting apps (Social, YouTube, OTTs, Games) auto-selected in onboarding/login.
  static const Set<String> defaultDistractingPackages = {
    'com.instagram.android',
    'com.google.android.youtube',
    'com.netflix.mediaclient',
    'in.startv.hotstar',
    'com.amazon.avod.thirdpartyclient',
    'com.jio.media.ondemand',
    'com.graymatrix.did',
    'com.sonyliv',
    'com.snapchat.android',
    'com.facebook.katana',
    'com.facebook.orca',
    'com.twitter.android',
    'com.reddit.frontpage',
    'com.zhiliaoapp.musically',
    'com.discord',
    'com.pinterest',
    'tv.twitch.android.app',
    'com.pubg.imobile',
    'com.dts.freefireth',
    'com.dts.freefiremax',
    'com.supercell.clashofclans',
    'com.supercell.brawlstars',
  };

  final Completer<void> _initCompleter = Completer<void>();
  final BlockerPlatform _blocker = BlockerPlatform();
  StreamSubscription<AuthState>? _authSub;
  bool _disposed = false;
  bool _handlingSegmentTransition = false;
  bool _syncingSessions = false;
  bool _syncingForceExits = false;
  bool _hasHydratedHistory = false;
  String _activeUserId = '';

  Future<void> get initializedFuture => _initCompleter.future;

  AppState() {
    Future<void>.microtask(_bootstrap);
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  String _k(String name) =>
      _activeUserId.isEmpty ? 'anon_$name' : 'u_${_activeUserId}_$name';

  /// Months follow India Standard Time (UTC+5:30).
  static String indiaMonthKey(DateTime dt) {
    final ist = dt.toUtc().add(const Duration(hours: 5, minutes: 30));
    return '${ist.year.toString().padLeft(4, '0')}-${ist.month.toString().padLeft(2, '0')}';
  }

  // Appearance (defaults to system mode)
  AppThemePreference themePreference = AppThemePreference.system;
  AppDestination currentDestination = AppDestination.dashboard;

  ThemeMode get themeMode {
    switch (themePreference) {
      case AppThemePreference.dark:
        return ThemeMode.dark;
      case AppThemePreference.light:
        return ThemeMode.light;
      case AppThemePreference.system:
        return ThemeMode.system;
    }
  }

  // Auth & Onboarding
  bool isAuthenticated = false;
  bool hasCompletedOnboarding = false;
  UserAccount account = const UserAccount();

  String onboardingHeardFrom = '';
  String onboardingBirthDob = '';
  int onboardingBirthYear = 2008;
  StringList onboardingExams = [];
  String onboardingFrequency = '';
  String onboardingSingleGo = '';
  StringList onboardingDistractions = [];
  String onboardingPhoneUsage = '';
  int dailyGoalHours = 2;
  StudyPlanType studyPlan = StudyPlanType.focusDeveloper;
  int selectedBlockCount = 2;

  // Long-term Focus Journey (cumulative study days; missed days NEVER reset)
  final Set<String> _studyDayKeys = {};
  int _remoteJourneyStudyDays = 0;
  int _journeyLastMilestone = 0; // 0, 14, 35, or 60
  StudyPlanType? pendingJourneyPromotion;

  int get journeyStudyDays =>
      math.max(_studyDayKeys.length, _remoteJourneyStudyDays);

  int get journeyLastMilestone => _journeyLastMilestone;

  double get journeyOverallProgress =>
      (journeyStudyDays / commonGroundMilestoneDays)
          .clamp(0.0, 1.0)
          .toDouble();

  StudyPlanType? get nextJourneyPlan {
    final d = journeyStudyDays;
    if (d < developerMilestoneDays) return StudyPlanType.focusDeveloper;
    if (d < achieverMilestoneDays) return StudyPlanType.focusAchiever;
    if (d < commonGroundMilestoneDays) return StudyPlanType.commonGround;
    return null;
  }

  int get nextJourneyTargetDays {
    final d = journeyStudyDays;
    if (d < developerMilestoneDays) return developerMilestoneDays;
    if (d < achieverMilestoneDays) return achieverMilestoneDays;
    return commonGroundMilestoneDays;
  }

  int get daysToNextJourneyMilestone =>
      math.max(0, nextJourneyTargetDays - journeyStudyDays);

  String get journeyProgressHeadline {
    final next = nextJourneyPlan;
    if (next == null) {
      return 'Common Ground reached · $journeyStudyDays study days';
    }
    final rem = daysToNextJourneyMilestone;
    return '$rem ${rem == 1 ? 'study day' : 'study days'} to ${next.displayName}';
  }

  // Server stats (read-only) + local ledger
  int _remoteFocusSeconds = 0;
  int _remoteCompletedBlocks = 0;
  int totalStudySeconds = 0;
  int completedStudyBlocksTotal = 0;
  int selectedDayIndex = 6;
  DashboardSettings settings = const DashboardSettings();

  final StringIntMap _dailyFocusSeconds = {};
  final StringIntMap _dailySessions = {};
  final StringBoolMap _dailyCleanFocus = {};
  final StringIntMap _dailyTotalScreenMs = {};
  final StringIntMap _dailyDistractingMs = {};
  final StringIntMap _weeklyDistractingMsHistory = {};
  final FocusLedgerList _sessionLedger = [];

  // Daily "Top X%" percentiles keyed by YYYY-MM-DD (IST)
  final Map<String, double> _weeklyPercentiles = {};

  double? get selectedDayTopPercentile =>
      _weeklyPercentiles[selectedDayStats.dateKey];

  // Sword celebration tracking
  int _lastCelebratedSwordLevel = 0;
  SwordRank? pendingSwordCelebration;

  // Streak break & reset tracking
  int _lastKnownStreak = 0;
  String _lastActiveStudyDateKey = '';
  String _lastStreakBrokenNotifiedKey = '';
  bool pendingStreakBrokenDialog = false;
  int brokenStreakPreviousCount = 0;

  // Server-backed Force Exit tracking (4 per IST month, with offline queue)
  int? _serverForceExitsLeft;
  bool isForceExitLoading = false;
  final ForceExitLedgerList _forceExitLedger = [];

  int get localForceExitsThisMonth {
    final curMonth = indiaMonthKey(DateTime.now().toUtc());
    return _forceExitLedger
        .where((e) => indiaMonthKey(e.usedAtUtc) == curMonth)
        .length;
  }

  int get unsyncedForceExitsThisMonth {
    final curMonth = indiaMonthKey(DateTime.now().toUtc());
    return _forceExitLedger
        .where((e) => !e.synced && indiaMonthKey(e.usedAtUtc) == curMonth)
        .length;
  }

  int get forceExitsLeft {
    final localCapLeft =
        math.max(0, maxForceExitsPerMonth - localForceExitsThisMonth);
    final server = _serverForceExitsLeft;
    if (server == null) return localCapLeft;
    final adjustedServer = math.max(0, server - unsyncedForceExitsThisMonth);
    return math.min(localCapLeft, adjustedServer);
  }

  // Leaderboard
  LeaderboardList leaderboard = [];
  bool isLeaderboardLoading = false;
  String? leaderboardError;

  // Native permissions & app blocker (locked during active sessions)
  bool hasUsagePermission = false;
  bool hasOverlayPermission = false;
  bool hasAccessibilityPermission = false;
  bool hasNotificationPermission = true;
  bool hasExactAlarmPermission = true;
  String lastForegroundPackage = '';
  bool isScreenTimeLoading = false;
  bool isLoadingApps = false;
  StringList selectedBlockedPackages = [];
  InstalledAppList installedApps = [];

  bool get canEditBlockedApps => !isTimerRunning;

  Set<String> detectInstalledDistractingPackages() {
    final detected = <String>{};
    for (final app in installedApps) {
      final pkg = app.packageName.toLowerCase();
      final lbl = app.label.toLowerCase();
      if (defaultDistractingPackages.contains(pkg) ||
          lbl.contains('instagram') ||
          lbl.contains('youtube') ||
          lbl.contains('netflix') ||
          lbl.contains('hotstar') ||
          lbl.contains('prime video') ||
          lbl.contains('jiocinema') ||
          lbl.contains('snapchat') ||
          lbl.contains('reddit') ||
          lbl.contains('facebook') ||
          lbl.contains('tiktok')) {
        detected.add(app.packageName);
      }
    }
    return detected;
  }

  Future<void> setBlockedPackagesBulk(List<String> packages) async {
    if (!canEditBlockedApps) return;
    selectedBlockedPackages = packages.toSet().toList();
    await _saveUserToDisk();
    await _pushBlockerConfig(enabled: false);
    await refreshPermissionsAndScreenTime();
    _safeNotify();
  }

  Future<void> refreshWeeklyPercentiles() async {
    if (!AuthService.isInitialized || !isAuthenticated) return;
    final map = await AuthService.fetchWeeklyPercentiles(daysBack: 7);
    if (map.isNotEmpty) {
      _weeklyPercentiles
        ..clear()
        ..addAll(map);
      _safeNotify();
    }
  }

  // Continuous multi-block Pomodoro state
  TimerOverlayMode overlayMode = TimerOverlayMode.pill;
  bool isTimerRunning = false;
  SegmentList activeSegments = const [
    PomodoroSegment(isBreak: false, minutes: 25),
    PomodoroSegment(isBreak: true, minutes: 5),
    PomodoroSegment(isBreak: false, minutes: 25),
  ];
  int currentSegmentIndex = 0;
  int segmentRemainingSeconds = 25 * 60;
  DateTime? sessionStartTime;
  int activeSegmentStartEpochMs = 0;
  int activeSegmentEndEpochMs = 0;
  String _sessionRunId = '';
  int _unsavedTicks = 0;
  Timer? _ticker;

  bool get hasSessionInProgress {
    if (isTimerRunning) return true;
    if (currentSegmentIndex > 0) return true;
    if (activeSegments.isNotEmpty &&
        segmentRemainingSeconds < activeSegments.first.totalSeconds) {
      return true;
    }
    return false;
  }

  // Offline synthesized ambient audio
  String selectedFocusMusic = AppConstants.focusMusicTracks.first;
  bool isFocusMusicPlaying = false;
  double focusAudioVolume = 0.65;

  final TaskList tasks = [];
  final LectureList lectures = [];

  static const _dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _weekdayNames = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];
  static const _monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  DateTime _dayAtOffset(int daysAgo) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day - daysAgo);
  }

  String _dateKey(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  String _weekKey(DateTime dt) {
    final monday = DateTime(dt.year, dt.month, dt.day - (dt.weekday - 1));
    return _dateKey(monday);
  }

  String _todayKey() => _dateKey(DateTime.now());

  bool get _shouldBlockNow => isTimerRunning && !currentSegment.isBreak;

  int get unsyncedFocusSeconds => _sessionLedger
      .where((e) => !e.synced && e.userId == _activeUserId)
      .fold(0, (a, b) => a + b.durationSeconds);

  int get displayedTotalFocusSeconds {
    final serverWithPending = _remoteFocusSeconds + unsyncedFocusSeconds;
    return math.max(totalStudySeconds, serverWithPending);
  }

  int get displayedCompletedBlocks =>
      math.max(_remoteCompletedBlocks, completedStudyBlocksTotal);

  int get totalStudyMinutes => displayedTotalFocusSeconds ~/ 60;
  double get totalStudyHours => displayedTotalFocusSeconds / 3600.0;

  static int parseBirthYearFromDob(String dob) {
    final parts = dob.trim().split(RegExp(r'[/\-.]'));
    if (parts.length == 3) {
      final raw = int.tryParse(parts[2]) ?? 0;
      if (raw >= 1900 && raw <= 2026) return raw;
      if (raw >= 0 && raw <= 99) {
        final cur2 = DateTime.now().year % 100;
        return raw <= cur2 ? 2000 + raw : 1900 + raw;
      }
    }
    return 2008;
  }

  Future<void> _pushBlockerConfig({required bool enabled}) async {
    try {
      await _blocker
          .setBlockedPackages(StringList.from(selectedBlockedPackages));
      await _blocker.setBlockingEnabled(enabled);
    } catch (_) {}
  }

  void _checkSwordMilestone({bool seedOnly = false}) {
    final eval = swordEvaluation;
    final lv = eval.currentRank.level;
    if (_lastCelebratedSwordLevel <= 0 || seedOnly) {
      _lastCelebratedSwordLevel = lv;
      return;
    }
    if (lv > _lastCelebratedSwordLevel) {
      _lastCelebratedSwordLevel = lv;
      pendingSwordCelebration = eval.currentRank;
    }
  }

  void dismissSwordCelebration() {
    if (pendingSwordCelebration == null) return;
    pendingSwordCelebration = null;
    _saveUserToDisk();
    _safeNotify();
  }

  void dismissJourneyPromotion() {
    if (pendingJourneyPromotion == null) return;
    pendingJourneyPromotion = null;
    _saveUserToDisk();
    _safeNotify();
  }

  void dismissStreakBrokenDialog() {
    pendingStreakBrokenDialog = false;
    _lastKnownStreak = 0;
    if (_lastActiveStudyDateKey.isNotEmpty) {
      _lastStreakBrokenNotifiedKey = _lastActiveStudyDateKey;
    }
    _saveUserToDisk();
    _safeNotify();
  }

  /// Collects every distinct study day (`YYYY-MM-DD`) where a session completed or >= 60s focused.
  /// Missed days NEVER remove entries from `_studyDayKeys`.
  void _syncStudyDayKeysFromDailyMaps() {
    for (final k in {..._dailySessions.keys, ..._dailyFocusSeconds.keys}) {
      if ((_dailySessions[k] ?? 0) > 0 || (_dailyFocusSeconds[k] ?? 0) >= 60) {
        _studyDayKeys.add(k);
      }
    }
    for (final s in _sessionLedger) {
      if (s.userId != _activeUserId) continue;
      if (s.completed || s.durationSeconds >= 60) {
        _studyDayKeys.add(_dateKey(s.startedAtUtc.toLocal()));
      }
    }
  }

  /// Evaluates the 14 / 35 / 60 cumulative study-day progression without overriding manual choices
  /// made after a milestone was already passed.
  Future<void> _evaluateJourneyProgression({
    bool allowModal = true,
    bool syncRemote = true,
  }) async {
    _syncStudyDayKeysFromDailyMaps();
    final days = journeyStudyDays;
    bool promoted = false;
    bool milestoneChanged = false;

    if (days >= commonGroundMilestoneDays &&
        _journeyLastMilestone < commonGroundMilestoneDays) {
      _journeyLastMilestone = commonGroundMilestoneDays;
      milestoneChanged = true;
      if (studyPlan != StudyPlanType.commonGround) {
        studyPlan = StudyPlanType.commonGround;
        if (!hasSessionInProgress) {
          _configureDefaultPomodoro(blockCount: selectedBlockCount);
        }
        if (allowModal) {
          pendingJourneyPromotion = StudyPlanType.commonGround;
        }
        promoted = true;
      }
    } else if (days >= achieverMilestoneDays &&
        _journeyLastMilestone < achieverMilestoneDays) {
      _journeyLastMilestone = achieverMilestoneDays;
      milestoneChanged = true;
      if (studyPlan == StudyPlanType.focusBuilder ||
          studyPlan == StudyPlanType.focusDeveloper) {
        studyPlan = StudyPlanType.focusAchiever;
        if (!hasSessionInProgress) {
          _configureDefaultPomodoro(blockCount: selectedBlockCount);
        }
        if (allowModal) {
          pendingJourneyPromotion = StudyPlanType.focusAchiever;
        }
        promoted = true;
      }
    } else if (days >= developerMilestoneDays &&
        _journeyLastMilestone < developerMilestoneDays) {
      _journeyLastMilestone = developerMilestoneDays;
      milestoneChanged = true;
      if (studyPlan == StudyPlanType.focusBuilder) {
        studyPlan = StudyPlanType.focusDeveloper;
        if (!hasSessionInProgress) {
          _configureDefaultPomodoro(blockCount: selectedBlockCount);
        }
        if (allowModal) {
          pendingJourneyPromotion = StudyPlanType.focusDeveloper;
        }
        promoted = true;
      }
    }

    if (promoted || milestoneChanged) {
      await _saveUserToDisk();
      if (syncRemote && AuthService.isInitialized && _activeUserId.isNotEmpty) {
        unawaited(AuthService.saveJourneyState(
          userId: _activeUserId,
          studyPlanIndex: studyPlan.index,
          journeyStudyDays: days,
          journeyLastMilestone: _journeyLastMilestone,
        ));
      }
      _safeNotify();
    }
  }

  /// Checks whether the user missed at least one full calendar day without doing a session.
  /// If so, resets the streak to 0 and triggers `"You Broke Your Streak. Let's Start Fresh"` once.
  void _evaluateStreakBreak({bool canShowDialog = true}) {
    _syncStudyDayKeysFromDailyMaps();

    String latestKey = _lastActiveStudyDateKey;
    for (final k in _studyDayKeys) {
      if (k.compareTo(latestKey) > 0) {
        latestKey = k;
      }
    }
    if (latestKey.isEmpty) {
      pendingStreakBrokenDialog = false;
      return;
    }

    _lastActiveStudyDateKey = latestKey;
    final lastDt = DateTime.tryParse(latestKey);
    if (lastDt == null) return;

    final todayDt = _dayAtOffset(0);
    final todayUtc = DateTime.utc(todayDt.year, todayDt.month, todayDt.day);
    final lastUtc = DateTime.utc(lastDt.year, lastDt.month, lastDt.day);
    final daysSinceLast = todayUtc.difference(lastUtc).inDays;

    if (daysSinceLast <= 1) {
      final cur = currentStreak;
      if (cur > 0) {
        _lastKnownStreak = cur;
      }
      pendingStreakBrokenDialog = false;
    } else if (canShowDialog &&
        _hasHydratedHistory &&
        _lastStreakBrokenNotifiedKey != latestKey) {
      brokenStreakPreviousCount = math.max(_lastKnownStreak, 1);
      pendingStreakBrokenDialog = true;
    }
  }

  void checkDailyStatusOnResume() {
    _evaluateStreakBreak(canShowDialog: _hasHydratedHistory);
    unawaited(_evaluateJourneyProgression(allowModal: true, syncRemote: true));
    _safeNotify();
  }

  void _scheduleSwordReminder() {
    final eval = swordEvaluation;
    final next = eval.nextRank;
    String title;
    String body;
    if (next == null) {
      title = 'Eternal Rank Achieved';
      body =
          'You hold ${eval.currentRank.title}. Focus today to defend your #1 spot.';
    } else if (next.level == 10) {
      final et = eval.eternal;
      final remH =
          math.max(0.0, EternalRequirements.targetHours - et.lifetimeHours);
      final remW = math.max(
        0,
        EternalRequirements.targetConsistentWeeks - et.consistentWeeks,
      );
      final remD = math.max(
        0,
        EternalRequirements.targetLowDistractionWeeks - et.lowDistractionWeeks,
      );
      title = '${next.name} Sword Progress';
      body =
          '${remH.toStringAsFixed(1)}h, $remW consistent wk(s), and $remD clean wk(s) left for ${next.title}.';
    } else {
      final remSec = math.max(
        0,
        ((next.requiredHours - eval.totalFocusHours) * 3600).round(),
      );
      title = '${formatDurationCompact(remSec)} from ${next.name}';
      body =
          'You hold ${eval.currentRank.name}. Focus ${formatDurationCompact(remSec)} more to unlock ${next.title}!';
    }
    unawaited(NativeBridge.scheduleDailySwordReminder(
      title: title,
      body: body,
      hour: 19,
      minute: 0,
    ));
  }

  void _syncDailyStatsFromLocalLedger() {
    final ledgerSecs = <String, int>{};
    final ledgerCount = <String, int>{};
    for (final s in _sessionLedger) {
      if (s.userId != _activeUserId) continue;
      final k = _dateKey(s.startedAtUtc.toLocal());
      ledgerSecs[k] = (ledgerSecs[k] ?? 0) + s.durationSeconds;
      if (s.completed) {
        ledgerCount[k] = (ledgerCount[k] ?? 0) + 1;
      }
    }
    ledgerSecs.forEach((k, secs) {
      if (secs > (_dailyFocusSeconds[k] ?? 0)) {
        _dailyFocusSeconds[k] = secs;
      }
    });
    ledgerCount.forEach((k, cnt) {
      if (cnt > (_dailySessions[k] ?? 0)) {
        _dailySessions[k] = cnt;
      }
    });
    _syncStudyDayKeysFromDailyMaps();
  }

  Future<void> _mergeFocusHistoryFromSupabase(String userId) async {
    try {
      final remoteSessions =
          await AuthService.fetchRecentFocusSessions(userId, days: 365);
      if (_activeUserId != userId) return;

      final combinedSecs = <String, int>{};
      final combinedCount = <String, int>{};
      final remoteIds = <String>{};

      for (final s in remoteSessions) {
        if (s.id.isNotEmpty) remoteIds.add(s.id);
        final k = _dateKey(s.startedAtUtc.toLocal());
        combinedSecs[k] = (combinedSecs[k] ?? 0) + s.durationSeconds;
        if (s.completed) {
          combinedCount[k] = (combinedCount[k] ?? 0) + 1;
        }
        if (s.completed || s.durationSeconds >= 60) {
          _studyDayKeys.add(k);
        }
      }

      for (final local in _sessionLedger) {
        if (local.userId != userId || local.synced) continue;
        if (local.id.isNotEmpty && remoteIds.contains(local.id)) continue;
        final k = _dateKey(local.startedAtUtc.toLocal());
        combinedSecs[k] = (combinedSecs[k] ?? 0) + local.durationSeconds;
        if (local.completed) {
          combinedCount[k] = (combinedCount[k] ?? 0) + 1;
        }
        if (local.completed || local.durationSeconds >= 60) {
          _studyDayKeys.add(k);
        }
      }

      combinedSecs.forEach((k, secs) {
        if (secs > (_dailyFocusSeconds[k] ?? 0)) {
          _dailyFocusSeconds[k] = secs;
        }
      });
      combinedCount.forEach((k, cnt) {
        if (cnt > (_dailySessions[k] ?? 0)) {
          _dailySessions[k] = cnt;
        }
      });
      _syncStudyDayKeysFromDailyMaps();
    } catch (_) {}
  }

  String _phaseLabelForSegment(int idx) {
    final clamped = idx.clamp(0, activeSegments.length - 1);
    int studyIndex = 0;
    int totalStudies = 0;
    for (int i = 0; i < activeSegments.length; i++) {
      if (!activeSegments[i].isBreak) {
        totalStudies++;
        if (i <= clamped) studyIndex++;
      }
    }
    final seg = activeSegments[clamped];
    if (seg.isBreak) return 'Break · ${seg.minutes}m';
    return totalStudies > 1 ? 'Focus $studyIndex of $totalStudies' : 'Deep Focus';
  }

  _TransitionCopy _transitionCopyAfterSegment(int finishedIdx) {
    final hasNext = finishedIdx + 1 < activeSegments.length;
    if (!hasNext) {
      final focusBlocks = activeSegments.where((s) => !s.isBreak).length;
      final focusLabel = formatDurationCompact(totalSessionFocusOnlySeconds);
      return _TransitionCopy(
        kind: 'session_complete',
        title: 'Session complete!',
        body: focusBlocks > 1
            ? 'Finished all $focusBlocks focus blocks ($focusLabel focused). Great discipline!'
            : 'Finished your $focusLabel focus block. Nice work!',
      );
    }
    final nextIdx = finishedIdx + 1;
    final nextSeg = activeSegments[nextIdx];
    final nextLabel = _phaseLabelForSegment(nextIdx);
    if (nextSeg.isBreak) {
      return _TransitionCopy(
        kind: 'break_start',
        title: 'Break started · ${nextSeg.minutes}m',
        body:
            'Great work! Rest your eyes — your next focus block starts automatically.',
      );
    }
    return _TransitionCopy(
      kind: 'focus_start',
      title: 'Back to Focus · ${nextSeg.minutes}m',
      body: 'Break is over! Starting $nextLabel. Blocked apps are locked.',
    );
  }

  String _buildPhaseScheduleJson() {
    if (_sessionRunId.isEmpty) {
      _sessionRunId = AuthService.generateUuidV4();
    }
    final events = <JsonMap>[];
    int cursorEndMs = activeSegmentEndEpochMs;
    int elapsedAfterCurrent =
        sessionElapsedBeforeCurrentSegmentSeconds + currentSegment.totalSeconds;

    for (int i = currentSegmentIndex; i < activeSegments.length; i++) {
      final copy = _transitionCopyAfterSegment(i);
      final hasNext = i + 1 < activeSegments.length;
      if (hasNext) {
        final nextSeg = activeSegments[i + 1];
        final nextEndMs = cursorEndMs + nextSeg.totalSeconds * 1000;
        events.add({
          'index': i,
          'triggerAtMs': cursorEndMs,
          'kind': copy.kind,
          'title': copy.title,
          'body': copy.body,
          'nextLabel': _phaseLabelForSegment(i + 1),
          'nextIsBreak': nextSeg.isBreak,
          'nextSegTotalSec': nextSeg.totalSeconds,
          'nextEndEpochMs': nextEndMs,
          'nextElapsedBeforeSec': elapsedAfterCurrent,
        });
        cursorEndMs = nextEndMs;
        elapsedAfterCurrent += nextSeg.totalSeconds;
      } else {
        events.add({
          'index': i,
          'triggerAtMs': cursorEndMs,
          'kind': copy.kind,
          'title': copy.title,
          'body': copy.body,
          'nextLabel': '',
          'nextIsBreak': false,
          'nextSegTotalSec': 0,
          'nextEndEpochMs': 0,
          'nextElapsedBeforeSec': elapsedAfterCurrent,
        });
      }
    }

    return jsonEncode({
      'runId': _sessionRunId,
      'overlayEnabled': settings.enableSystemOverlay,
      'sessionTotalSec': totalSessionPlannedSeconds,
      'events': events,
    });
  }

  Future<void> _bootstrap() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedTheme = prefs.getString('global_theme_mode') ?? 'system';
      themePreference = AppThemePreference.values.firstWhere(
        (e) => e.name == savedTheme,
        orElse: () => AppThemePreference.system,
      );
      unawaited(NativeBridge.setLauncherIconTheme(themePreference.name));

      await AuthService.initialize();

      _authSub = AuthService.authStateChanges.listen((data) {
        final user = data.session?.user;
        if (data.event == AuthChangeEvent.signedOut || user == null) {
          if (isAuthenticated || _activeUserId.isNotEmpty) {
            _clearInMemoryUserData();
            _safeNotify();
          }
        } else if (user.id != _activeUserId || !isAuthenticated) {
          unawaited(_attachUser(user));
        }
      });

      final existing = AuthService.currentUser;
      if (existing != null) {
        await _attachUser(existing);
      } else {
        await refreshPermissionsAndScreenTime();
      }
    } catch (_) {
      _configureDefaultPomodoro(blockCount: 2);
    } finally {
      if (!_initCompleter.isCompleted) _initCompleter.complete();
      _safeNotify();
    }
  }

  void _clearInMemoryUserData() {
    _stopRunningInternals();
    unawaited(NativeBridge.stopFocusAudio());
    isFocusMusicPlaying = false;
    _activeUserId = '';
    _hasHydratedHistory = false;
    isAuthenticated = false;
    hasCompletedOnboarding = false;
    account = const UserAccount();
    onboardingHeardFrom = '';
    onboardingBirthDob = '';
    onboardingBirthYear = 2008;
    onboardingExams = [];
    onboardingFrequency = '';
    onboardingSingleGo = '';
    onboardingDistractions = [];
    onboardingPhoneUsage = '';
    dailyGoalHours = 2;
    studyPlan = StudyPlanType.focusDeveloper;
    selectedBlockCount = 2;
    _studyDayKeys.clear();
    _remoteJourneyStudyDays = 0;
    _journeyLastMilestone = 0;
    pendingJourneyPromotion = null;
    _remoteFocusSeconds = 0;
    _remoteCompletedBlocks = 0;
    totalStudySeconds = 0;
    completedStudyBlocksTotal = 0;
    _lastCelebratedSwordLevel = 0;
    pendingSwordCelebration = null;
    _lastKnownStreak = 0;
    _lastActiveStudyDateKey = '';
    _lastStreakBrokenNotifiedKey = '';
    pendingStreakBrokenDialog = false;
    brokenStreakPreviousCount = 0;
    _serverForceExitsLeft = null;
    _forceExitLedger.clear();
    selectedDayIndex = 6;
    settings = const DashboardSettings();
    _dailyFocusSeconds.clear();
    _dailySessions.clear();
    _dailyCleanFocus.clear();
    _dailyTotalScreenMs.clear();
    _dailyDistractingMs.clear();
    _weeklyDistractingMsHistory.clear();
    _weeklyPercentiles.clear();
    _sessionLedger.clear();
    leaderboard = [];
    leaderboardError = null;
    selectedBlockedPackages = [];
    tasks.clear();
    lectures.clear();
    currentDestination = AppDestination.dashboard;
    _configureDefaultPomodoro(blockCount: 2);
    unawaited(_pushBlockerConfig(enabled: false));
  }

  Future<void> _attachUser(User user) async {
    _clearInMemoryUserData();
    _activeUserId = user.id;
    isAuthenticated = true;

    final provider = user.appMetadata['provider']?.toString() ?? '';
    final metaName = (user.userMetadata?['full_name'] ??
            user.userMetadata?['name'] ??
            user.userMetadata?['display_name'] ??
            '')
        .toString()
        .trim();
    final metaParent =
        (user.userMetadata?['parent_email']?.toString() ?? '').trim();

    account = UserAccount(
      userId: user.id,
      email: user.email ?? '',
      displayName: metaName.length >= 2
          ? metaName.substring(0, math.min(24, metaName.length))
          : '',
      parentEmail: AuthService.isValidEmail(metaParent) ? metaParent : '',
      isSignedIn: true,
      isGoogleAuth: provider == 'google',
    );

    await _loadUserFromDisk();
    _safeNotify();

    await Future.wait([
      _hydrateFromSupabase(user.id),
      syncPendingSessions(),
      refreshPermissionsAndScreenTime(),
    ]);
    await refreshLeaderboard();
    await loadForceExitsLeft();
    _scheduleSwordReminder();
    _safeNotify();
  }

  Future<void> _hydrateFromSupabase(String userId) async {
    if (!AuthService.isInitialized || userId.isEmpty) {
      _hasHydratedHistory = true;
      _evaluateStreakBreak(canShowDialog: true);
      return;
    }
    try {
      final profile = await AuthService.fetchProfile(userId);
      if (_activeUserId != userId) return;
      if (profile != null) {
        final dn = (profile['display_name'] as String?)?.trim() ?? '';
        account = account.copyWith(
          displayName: dn.isNotEmpty ? dn : account.displayName,
          showOnLeaderboard: profile['show_on_leaderboard'] as bool? ?? true,
        );
      }

      final ob = await AuthService.fetchOnboarding(userId);
      if (_activeUserId != userId) return;
      final journeyMeta = await AuthService.fetchJourneyMetadata();
      if (_activeUserId != userId) return;

      if (ob != null) {
        hasCompletedOnboarding = true;
        onboardingHeardFrom = ob['heard_from'] as String? ?? onboardingHeardFrom;
        onboardingBirthYear =
            (ob['birth_year'] as num?)?.toInt() ?? onboardingBirthYear;
        final ex = ob['exams'];
        if (ex is List) onboardingExams = ex.map((e) => e.toString()).toList();
        onboardingFrequency =
            ob['study_frequency'] as String? ?? onboardingFrequency;
        onboardingSingleGo =
            ob['single_go_duration'] as String? ?? onboardingSingleGo;
        final dist = ob['distractions'];
        if (dist is List) {
          onboardingDistractions = dist.map((e) => e.toString()).toList();
        }
        onboardingPhoneUsage =
            ob['phone_usage'] as String? ?? onboardingPhoneUsage;
        dailyGoalHours =
            ((ob['daily_goal_hours'] as num?)?.toInt() ?? dailyGoalHours)
                .clamp(1, 24);
      }

      // Resolve exact StudyPlanType across user_metadata (0..3) and onboarding (0..2/3)
      final obPlanIdx = (ob?['study_plan'] as num?)?.toInt();
      final resolvedPlanIdx = journeyMeta.studyPlanIndex ?? obPlanIdx;
      if (resolvedPlanIdx != null) {
        studyPlan = StudyPlanType.values[
            resolvedPlanIdx.clamp(0, StudyPlanType.values.length - 1)];
      }
      final obJourneyDays = (ob?['journey_study_days'] as num?)?.toInt() ?? 0;
      final obLastMilestone =
          (ob?['journey_last_milestone'] as num?)?.toInt() ?? 0;
      _remoteJourneyStudyDays = math.max(
        _remoteJourneyStudyDays,
        math.max(journeyMeta.studyDays, obJourneyDays),
      );
      _journeyLastMilestone = math.max(
        _journeyLastMilestone,
        math.max(journeyMeta.lastMilestone, obLastMilestone),
      );

      if (ob != null) {
        account = account.copyWith(birthYear: onboardingBirthYear);
        if (!hasSessionInProgress) {
          _configureDefaultPomodoro(blockCount: selectedBlockCount);
        }
      }

      // Restore parent email across logins/reinstalls
      final metaParent = await AuthService.fetchUserMetadataParentEmail();
      if (_activeUserId != userId) return;
      final profileParent = (profile?['parent_email']?.toString() ?? '').trim();
      final obParent = (ob?['parent_email']?.toString() ?? '').trim();
      final localParent = account.parentEmail.trim();
      final resolvedParent = [
        metaParent,
        profileParent,
        obParent,
        localParent,
      ].firstWhere(
        (e) => AuthService.isValidEmail(e),
        orElse: () => '',
      );
      if (resolvedParent.isNotEmpty) {
        account = account.copyWith(parentEmail: resolvedParent);
        if (!AuthService.isValidEmail(metaParent)) {
          unawaited(AuthService.saveParentEmail(
            userId: userId,
            parentEmail: resolvedParent,
          ));
        }
      }

      final stats = await AuthService.fetchUserStats(userId);
      if (_activeUserId != userId) return;
      if (stats != null) {
        _remoteFocusSeconds = stats.totalFocusSeconds;
        _remoteCompletedBlocks = stats.completedBlocks;
      }

      await _mergeFocusHistoryFromSupabase(userId);
      if (_activeUserId != userId) return;

      await _evaluateJourneyProgression(allowModal: true, syncRemote: true);
      if (journeyMeta.studyPlanIndex == null && hasCompletedOnboarding) {
        unawaited(AuthService.saveJourneyState(
          userId: userId,
          studyPlanIndex: studyPlan.index,
          journeyStudyDays: journeyStudyDays,
          journeyLastMilestone: _journeyLastMilestone,
        ));
      }

      _checkSwordMilestone(seedOnly: _lastCelebratedSwordLevel <= 0);
      await _saveUserToDisk();
    } catch (_) {
    } finally {
      if (_activeUserId == userId) {
        _hasHydratedHistory = true;
        _evaluateStreakBreak(canShowDialog: true);
        await _saveUserToDisk();
        _safeNotify();
      }
    }
  }

  Future<void> markExistingLoginReady() async {
    final user = AuthService.currentUser;
    if (user != null) {
      if (_activeUserId != user.id) {
        await _attachUser(user);
      } else {
        final provider = user.appMetadata['provider']?.toString() ?? '';
        final metaName = (user.userMetadata?['full_name'] ??
                user.userMetadata?['name'] ??
                user.userMetadata?['display_name'] ??
                '')
            .toString()
            .trim();
        account = account.copyWith(
          userId: user.id,
          email: user.email ?? account.email,
          displayName: account.displayName.isNotEmpty
              ? account.displayName
              : (metaName.length >= 2
                  ? metaName.substring(0, math.min(24, metaName.length))
                  : 'Scholar'),
          isSignedIn: true,
          isGoogleAuth: provider == 'google',
        );
      }
      if (AuthService.isInitialized &&
          AuthService.isValidDisplayName(account.displayName)) {
        try {
          await AuthService.updateProfile(
            userId: user.id,
            displayName: account.displayName,
            showOnLeaderboard: account.showOnLeaderboard,
          );
        } catch (_) {}
      }
    }
    hasCompletedOnboarding = true;
    _checkSwordMilestone(seedOnly: _lastCelebratedSwordLevel <= 0);
    await _saveUserToDisk();
    _scheduleSwordReminder();
    _safeNotify();
  }

  // ===== Force Exit (4 per IST month, server-enforced + offline queue) =====

  Future<void> syncPendingForceExits() async {
    if (_syncingForceExits ||
        !AuthService.isInitialized ||
        _activeUserId.isEmpty) return;
    _syncingForceExits = true;
    try {
      final curMonth = indiaMonthKey(DateTime.now().toUtc());
      _forceExitLedger.removeWhere(
        (e) => e.synced && indiaMonthKey(e.usedAtUtc) != curMonth,
      );

      final pending = _forceExitLedger.where((e) => !e.synced).toList();
      for (final entry in pending) {
        try {
          final res = await AuthService.useForceExit(
            id: entry.id,
            usedAtUtc: entry.usedAtUtc,
          );
          final idx = _forceExitLedger.indexWhere((e) => e.id == entry.id);
          if (idx != -1) {
            _forceExitLedger[idx] = _forceExitLedger[idx].copyWith(synced: true);
          }
          if (res == -1) {
            _serverForceExitsLeft = 0;
          } else {
            _serverForceExitsLeft = res;
          }
        } catch (_) {
          break;
        }
      }
      await _saveUserToDisk();
    } finally {
      _syncingForceExits = false;
      _safeNotify();
    }
  }

  Future<int> loadForceExitsLeft() async {
    if (!AuthService.isInitialized || _activeUserId.isEmpty) {
      return forceExitsLeft;
    }
    isForceExitLoading = true;
    _safeNotify();
    try {
      await syncPendingForceExits();
      final left = await AuthService.fetchForceExitsLeft();
      _serverForceExitsLeft = left;
      await _saveUserToDisk();
    } catch (_) {
    } finally {
      isForceExitLoading = false;
      _safeNotify();
    }
    return forceExitsLeft;
  }

  Future<ForceExitAttemptResult> attemptForceExit() async {
    final nowUtc = DateTime.now().toUtc();
    final newId = AuthService.generateUuidV4();

    if (forceExitsLeft <= 0) {
      return const ForceExitAttemptResult(allowed: false, remaining: 0);
    }

    if (AuthService.isInitialized && _activeUserId.isNotEmpty) {
      try {
        await syncPendingForceExits();
        final result = await AuthService.useForceExit(id: newId);
        if (result == -1) {
          _serverForceExitsLeft = 0;
          await _saveUserToDisk();
          _safeNotify();
          return const ForceExitAttemptResult(allowed: false, remaining: 0);
        }
        _serverForceExitsLeft = result;
        _forceExitLedger.add(
          ForceExitEntry(id: newId, usedAtUtc: nowUtc, synced: true),
        );
        completeEmergencyStop();
        await _saveUserToDisk();
        return ForceExitAttemptResult(
          allowed: true,
          remaining: forceExitsLeft,
          usedOffline: false,
        );
      } catch (_) {}
    }

    if (localForceExitsThisMonth >= maxForceExitsPerMonth) {
      return const ForceExitAttemptResult(allowed: false, remaining: 0);
    }

    _forceExitLedger.add(
      ForceExitEntry(id: newId, usedAtUtc: nowUtc, synced: false),
    );
    completeEmergencyStop();
    await _saveUserToDisk();
    return ForceExitAttemptResult(
      allowed: true,
      remaining: forceExitsLeft,
      usedOffline: true,
    );
  }

  void _recordFocusSession({
    required DateTime startUtc,
    required DateTime endUtc,
    required bool completed,
  }) {
    if (_activeUserId.isEmpty) return;
    final nowUtc = DateTime.now().toUtc();
    DateTime clampedEnd = endUtc.isAfter(nowUtc) ? nowUtc : endUtc;
    DateTime clampedStart = startUtc.toUtc();

    final earliest = nowUtc.subtract(const Duration(days: 7));
    if (clampedEnd.isBefore(earliest)) return;
    if (clampedStart.isBefore(earliest)) clampedStart = earliest;

    for (final existing in _sessionLedger) {
      if (existing.userId != _activeUserId) continue;
      if (clampedStart.isBefore(existing.endedAtUtc) &&
          clampedEnd.isAfter(existing.startedAtUtc)) {
        clampedStart = existing.endedAtUtc;
      }
    }

    final secs = clampedEnd.difference(clampedStart).inSeconds;
    if (secs < (completed ? 1 : 10)) return;
    final capped = secs.clamp(1, 14400);

    _sessionLedger.add(FocusSessionEntry(
      id: AuthService.generateUuidV4(),
      userId: _activeUserId,
      startedAtUtc: clampedStart,
      durationSeconds: capped,
      completed: completed,
      synced: false,
    ));

    if (completed || capped >= 60) {
      final k = _dateKey(clampedStart.toLocal());
      _studyDayKeys.add(k);
      if (k.compareTo(_lastActiveStudyDateKey) > 0) {
        _lastActiveStudyDateKey = k;
      }
    }
  }

  Future<void> syncPendingSessions() async {
    if (_syncingSessions ||
        !AuthService.isInitialized ||
        _activeUserId.isEmpty) return;
    _syncingSessions = true;
    try {
      final cutoff = DateTime.now().toUtc().subtract(const Duration(days: 7));
      _sessionLedger
          .removeWhere((e) => !e.synced && e.startedAtUtc.isBefore(cutoff));

      final pending = _sessionLedger
          .where((e) => !e.synced && e.userId == _activeUserId)
          .toList();
      if (pending.isNotEmpty) {
        final syncedIds = await AuthService.syncFocusSessions(pending);
        for (int i = 0; i < _sessionLedger.length; i++) {
          if (syncedIds.contains(_sessionLedger[i].id)) {
            _sessionLedger[i] = _sessionLedger[i].copyWith(synced: true);
          }
        }
        await _saveUserToDisk();
      }
      final stats = await AuthService.fetchUserStats(_activeUserId);
      if (stats != null) {
        _remoteFocusSeconds = stats.totalFocusSeconds;
        _remoteCompletedBlocks = stats.completedBlocks;
      }
      await _mergeFocusHistoryFromSupabase(_activeUserId);
      await _evaluateJourneyProgression(allowModal: true, syncRemote: true);
      _evaluateStreakBreak(canShowDialog: _hasHydratedHistory);
      _checkSwordMilestone();
      _scheduleSwordReminder();
      unawaited(syncPendingForceExits());
    } catch (_) {
    } finally {
      _syncingSessions = false;
      _safeNotify();
    }
  }

  Future<void> refreshLeaderboard() async {
    if (!AuthService.isInitialized || !isAuthenticated) return;
    isLeaderboardLoading = true;
    leaderboardError = null;
    _safeNotify();
    try {
      leaderboard = await AuthService.fetchLeaderboard(maxRows: 50);
      unawaited(refreshWeeklyPercentiles());
    } catch (e) {
      leaderboardError = AuthService.friendlyError(e);
    } finally {
      isLeaderboardLoading = false;
      _safeNotify();
    }
  }

  Future<void> setThemePreference(AppThemePreference pref) async {
    themePreference = pref;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('global_theme_mode', pref.name);
    await NativeBridge.setLauncherIconTheme(pref.name);
    _safeNotify();
  }

  /// Changes the user's Focus Plan choice manually and persists it locally & in Supabase.
  Future<bool> setStudyPlan(StudyPlanType plan) async {
    studyPlan = plan;
    final appliedNow = !hasSessionInProgress;
    if (appliedNow) {
      _configureDefaultPomodoro(blockCount: selectedBlockCount);
    }
    await _saveUserToDisk();
    _safeNotify();

    if (AuthService.isInitialized && _activeUserId.isNotEmpty) {
      unawaited(AuthService.saveJourneyState(
        userId: _activeUserId,
        studyPlanIndex: plan.index,
        journeyStudyDays: journeyStudyDays,
        journeyLastMilestone: _journeyLastMilestone,
      ));
    }
    return appliedNow;
  }

  Future<void> setDailyGoalHours(int hours) async {
    dailyGoalHours = hours.clamp(1, 24);
    await _saveUserToDisk();
    _safeNotify();

    if (AuthService.isInitialized && _activeUserId.isNotEmpty) {
      try {
        await AuthService.updateStudyPreferences(
          userId: _activeUserId,
          dailyGoalHours: dailyGoalHours,
        );
      } catch (_) {}
    }
  }

  Future<void> completeOnboarding({
    required String displayName,
    required String heardFrom,
    String birthDob = '',
    required String currentClass,
    required String board,
    required StringList exams,
    required String studyFrequency,
    required String singleGoDuration,
    required StringList distractions,
    required String phoneUsage,
    required int dailyStudyHours,
    required StudyPlanType plan,
    required String parentEmail,
    StringList? initialBlockedPackages,
  }) async {
    final cleanName = displayName.trim();
    final cleanParent = parentEmail.trim();
    final birthYear =
        birthDob.trim().isNotEmpty ? parseBirthYearFromDob(birthDob) : 2008;

    hasCompletedOnboarding = true;
    onboardingHeardFrom = heardFrom;
    onboardingBirthDob = birthDob.trim();
    onboardingBirthYear = birthYear;
    onboardingExams = StringList.from(exams);
    onboardingFrequency = studyFrequency;
    onboardingSingleGo = singleGoDuration;
    onboardingDistractions = StringList.from(distractions);
    onboardingPhoneUsage = phoneUsage;
    dailyGoalHours = dailyStudyHours.clamp(1, 24);
    studyPlan = plan;
    _journeyLastMilestone = 0;
    if (initialBlockedPackages != null) {
      selectedBlockedPackages = StringList.from(initialBlockedPackages);
    }

    account = account.copyWith(
      displayName: cleanName,
      dob: birthDob.trim(),
      birthYear: birthYear,
      currentClass: currentClass,
      board: board,
      parentEmail: cleanParent,
    );

    _configureDefaultPomodoro(blockCount: selectedBlockCount);
    _checkSwordMilestone(seedOnly: true);
    await _pushBlockerConfig(enabled: false);
    await _saveUserToDisk();

    if (AuthService.isInitialized && _activeUserId.isNotEmpty) {
      try {
        if (AuthService.isValidDisplayName(cleanName)) {
          await AuthService.updateProfile(
            userId: _activeUserId,
            displayName: cleanName,
            showOnLeaderboard: account.showOnLeaderboard,
          );
        }
        await AuthService.upsertOnboarding(
          userId: _activeUserId,
          heardFrom: heardFrom,
          birthYear: birthYear,
          exams: exams,
          studyFrequency: studyFrequency,
          singleGoDuration: singleGoDuration,
          distractions: distractions,
          phoneUsage: phoneUsage,
          dailyGoalHours: dailyGoalHours,
          studyPlan: plan.index,
        );
        await AuthService.saveJourneyState(
          userId: _activeUserId,
          studyPlanIndex: plan.index,
          journeyStudyDays: journeyStudyDays,
          journeyLastMilestone: _journeyLastMilestone,
        );
        if (AuthService.isValidEmail(cleanParent)) {
          await AuthService.saveParentEmail(
            userId: _activeUserId,
            parentEmail: cleanParent,
          );
        }
      } catch (_) {}
      await refreshLeaderboard();
    }
    _scheduleSwordReminder();
    _safeNotify();
  }

  Future<String?> updateProfilePreferences({
    String? displayName,
    bool? showOnLeaderboard,
  }) async {
    try {
      if (displayName != null && !AuthService.isValidDisplayName(displayName)) {
        return 'Display name must be 2 to 24 characters.';
      }
      if (AuthService.isInitialized && _activeUserId.isNotEmpty) {
        await AuthService.updateProfile(
          userId: _activeUserId,
          displayName: displayName,
          showOnLeaderboard: showOnLeaderboard,
        );
      }
      account = account.copyWith(
        displayName: displayName?.trim() ?? account.displayName,
        showOnLeaderboard: showOnLeaderboard ?? account.showOnLeaderboard,
      );
      await _saveUserToDisk();
      await refreshLeaderboard();
      _safeNotify();
      return null;
    } catch (e) {
      return AuthService.friendlyError(e);
    }
  }

  Future<bool> updateParentEmail(String parentEmail) async {
    final clean = parentEmail.trim();
    account = account.copyWith(parentEmail: clean);
    await _saveUserToDisk();
    _safeNotify();
    if (AuthService.isInitialized && _activeUserId.isNotEmpty) {
      return AuthService.saveParentEmail(
        userId: _activeUserId,
        parentEmail: clean,
      );
    }
    return false;
  }

  Future<void> signOut() async {
    try {
      await AuthService.signOut();
    } catch (_) {}
    _clearInMemoryUserData();
    _safeNotify();
  }

  /// Permanently deletes the account's memory from the app (SharedPreferences,
  /// SecureStorage, blocker config, timers, daily reminder) and Supabase database.
  Future<DeleteAccountResult> deleteCurrentAccount() async {
    final uid = _activeUserId;
    DeleteAccountResult dbResult =
        const DeleteAccountResult(deletedFromAuth: false);

    try {
      if (AuthService.isInitialized && uid.isNotEmpty) {
        dbResult = await AuthService.deleteAccount(uid);
      } else {
        await AuthService.wipeLocalSession();
      }
    } catch (e) {
      dbResult = DeleteAccountResult(
        deletedFromAuth: false,
        error: AuthService.friendlyError(e),
      );
    }

    try {
      _stopRunningInternals();
      unawaited(NativeBridge.stopFocusAudio());
      await _pushBlockerConfig(enabled: false);
      try {
        await _blocker.setBlockedPackages([]);
      } catch (_) {}
      unawaited(NativeBridge.scheduleDailySwordReminder(title: '', body: ''));

      final prefs = await SharedPreferences.getInstance();
      final prefix = uid.isEmpty ? 'anon_' : 'u_${uid}_';
      final keysToRemove = prefs
          .getKeys()
          .where((k) =>
              k.startsWith(prefix) ||
              k == 'riodart_pending_onboarding_v3' ||
              k == 'riodart_pending_login_permissions')
          .toList();
      for (final k in keysToRemove) {
        await prefs.remove(k);
      }
    } catch (_) {}

    await AuthService.wipeLocalSession();
    _clearInMemoryUserData();
    _safeNotify();
    return dbResult;
  }

  int studyMinutesForPlan(StudyPlanType plan) {
    final bonusSteps = displayedCompletedBlocks ~/ 3;
    return (plan.baseStudyMinutes + bonusSteps * 5).clamp(15, 60);
  }

  int breakMinutesForPlan(StudyPlanType plan) {
    final s = studyMinutesForPlan(plan);
    return s >= 35 ? 10 : plan.baseBreakMinutes;
  }

  int totalMinutesForPlan(StudyPlanType plan, int blockCount) {
    final s = studyMinutesForPlan(plan);
    final b = breakMinutesForPlan(plan);
    final c = blockCount.clamp(1, 3);
    return (c * s) + ((c - 1) * b);
  }

  int get currentStudyBlockMinutes => studyMinutesForPlan(studyPlan);
  int get currentBreakBlockMinutes => breakMinutesForPlan(studyPlan);

  int get nextSessionPlannedMinutes =>
      totalMinutesForPlan(studyPlan, selectedBlockCount);

  List<PomodoroPresetOption> get pomodoroPresets {
    final s = currentStudyBlockMinutes;
    final b = currentBreakBlockMinutes;
    return List.generate(3, (i) {
      final count = i + 1;
      final total = (count * s) + ((count - 1) * b);
      final parts = <String>[];
      for (int k = 0; k < count; k++) {
        parts.add('$s');
        if (k < count - 1) parts.add('$b');
      }
      return PomodoroPresetOption(
        blockCount: count,
        totalMinutes: total,
        focusOnlyMinutes: count * s,
        formulaLabel: parts.join('+'),
      );
    });
  }

  PomodoroSegment get currentSegment =>
      activeSegments[currentSegmentIndex.clamp(0, activeSegments.length - 1)];

  int get sessionElapsedBeforeCurrentSegmentSeconds {
    int sum = 0;
    for (int i = 0; i < currentSegmentIndex && i < activeSegments.length; i++) {
      sum += activeSegments[i].totalSeconds;
    }
    return sum;
  }

  int get totalSessionPlannedSeconds =>
      activeSegments.fold(0, (acc, seg) => acc + seg.totalSeconds);

  int get totalSessionRemainingSeconds {
    int sum = segmentRemainingSeconds;
    for (int i = currentSegmentIndex + 1; i < activeSegments.length; i++) {
      sum += activeSegments[i].totalSeconds;
    }
    return sum;
  }

  int get totalSessionFocusOnlySeconds => activeSegments
      .where((s) => !s.isBreak)
      .fold(0, (acc, seg) => acc + seg.totalSeconds);

  double get overallTimelineProgress {
    final total = totalSessionPlannedSeconds;
    if (total <= 0) return 0.0;
    return ((total - totalSessionRemainingSeconds) / total)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  double get timerProgress {
    final total = currentSegment.totalSeconds;
    if (total <= 0) return 0.0;
    return (segmentRemainingSeconds / total).clamp(0.0, 1.0).toDouble();
  }

  String get currentPhaseLabel {
    int studyIndex = 0;
    int totalStudies = 0;
    for (int i = 0; i < activeSegments.length; i++) {
      if (!activeSegments[i].isBreak) {
        totalStudies++;
        if (i <= currentSegmentIndex) studyIndex++;
      }
    }
    if (currentSegment.isBreak) return 'Break · ${currentSegment.minutes}m';
    return totalStudies > 1
        ? 'Focus $studyIndex of $totalStudies'
        : (isTimerRunning ? 'Deep Focus' : studyPlan.displayName);
  }

  int get totalCompletedSessions =>
      _dailySessions.values.fold(0, (a, b) => a + b);

  int get currentStreak => _computeCurrentStreak(_dayAtOffset(0));

  int get bestFocusStreak => _computeBestStreak(
        _dailySessions.keys
            .where((k) =>
                (_dailySessions[k] ?? 0) > 0 ||
                (_dailyFocusSeconds[k] ?? 0) >= 60)
            .toSet(),
      );

  int get consistentStudyWeeksCount {
    final weeks = <String>{};
    for (final k in _studyDayKeys) {
      final dt = DateTime.tryParse(k);
      if (dt != null) weeks.add(_weekKey(dt));
    }
    return weeks.length;
  }

  int get lowDistractionWeeksCount {
    if (_weeklyDistractingMsHistory.isEmpty) return 0;
    const limitMs = 9 * 3600 * 1000;
    int count = 0;
    final currentWeek = _weekKey(DateTime.now());
    _weeklyDistractingMsHistory.forEach((wk, ms) {
      if (wk != currentWeek && ms < limitMs) {
        count++;
      } else if (wk == currentWeek &&
          ms < limitMs &&
          DateTime.now().weekday == 7) {
        count++;
      }
    });
    return count;
  }

  int get totalXp {
    final dailyGoalSecs = dailyGoalHours * 3600;
    int goalsMet = 0;
    int threeBonus = 0;
    for (final k in {..._dailyFocusSeconds.keys, ..._dailySessions.keys}) {
      if ((_dailyFocusSeconds[k] ?? 0) >= dailyGoalSecs) goalsMet++;
      if ((_dailySessions[k] ?? 0) >= 3) threeBonus++;
    }
    return SwordEngine.computeXp(
      totalCompletedSessions:
          math.max(totalCompletedSessions, displayedCompletedBlocks),
      dailyGoalsMetCount: goalsMet,
      threeSessionBonusDays: threeBonus,
      sevenDayMilestones: bestFocusStreak ~/ 7,
      thirtyDayMilestones: bestFocusStreak ~/ 30,
    );
  }

  SwordEvaluation get swordEvaluation => SwordEngine.evaluate(
        totalFocusHours: totalStudyHours,
        consistentStudyWeeks: consistentStudyWeeksCount,
        weeksUnder9hDistracting: lowDistractionWeeksCount,
        totalXp: totalXp,
      );

  /// Streak stays alive only if the user studied today or yesterday;
  /// missing a full calendar day resets it to 0.
  int _computeCurrentStreak(DateTime today) {
    int streak = 0;
    for (int i = 0; i < 365; i++) {
      final k = _dateKey(DateTime(today.year, today.month, today.day - i));
      final active = (_dailySessions[k] ?? 0) > 0 ||
          (_dailyFocusSeconds[k] ?? 0) >= 60 ||
          _studyDayKeys.contains(k);
      if (active) {
        streak++;
      } else if (i == 0) {
        continue;
      } else {
        break;
      }
    }
    return streak;
  }

  int _computeBestStreak(Set<String> keys) {
    final merged = {...keys, ..._studyDayKeys};
    if (merged.isEmpty) return 0;
    final dates = merged
        .map((k) => DateTime.tryParse(k))
        .whereType<DateTime>()
        .map((d) => DateTime.utc(d.year, d.month, d.day))
        .toList()
      ..sort();
    if (dates.isEmpty) return 0;
    int best = 1;
    int run = 1;
    for (int i = 1; i < dates.length; i++) {
      final diff = dates[i].difference(dates[i - 1]).inDays;
      if (diff == 1) {
        run++;
        if (run > best) best = run;
      } else if (diff > 1) {
        run = 1;
      }
    }
    return best;
  }

  List<DayStudyStats> get weeklyStats {
    return List.generate(7, (i) {
      final date = _dayAtOffset(6 - i);
      final key = _dateKey(date);
      final focusH = (_dailyFocusSeconds[key] ?? 0) / 3600.0;
      final totalH = (_dailyTotalScreenMs[key] ?? 0) / 3600000.0;
      final distH = (_dailyDistractingMs[key] ?? 0) / 3600000.0;
      return DayStudyStats(
        dateKey: key,
        dayLetter: _dayLetters[date.weekday - 1],
        dayNumber: date.day,
        focusHours: focusH,
        totalScreenHours: totalH,
        nonFocusScreenHours: math.max(0.0, totalH - focusH),
        distractingHours: distH,
        completedSessions: _dailySessions[key] ?? 0,
      );
    });
  }

  DayStudyStats get selectedDayStats =>
      weeklyStats[selectedDayIndex.clamp(0, 6)];

  String get selectedDayLabel {
    final idx = selectedDayIndex.clamp(0, 6);
    if (idx == 6) return 'Today';
    if (idx == 5) return 'Yesterday';
    final date = _dayAtOffset(6 - idx);
    return '${_weekdayNames[date.weekday - 1]}, ${_monthNames[date.month - 1]} ${date.day}';
  }

  List<PerformancePoint> get performanceData {
    return List.generate(14, (i) {
      final date = _dayAtOffset(13 - i);
      final key = _dateKey(date);
      final focusH = (_dailyFocusSeconds[key] ?? 0) / 3600.0;
      final totalH = (_dailyTotalScreenMs[key] ?? 0) / 3600000.0;
      return PerformancePoint(
        dateKey: key,
        label: '${date.day}',
        focusHours: focusH,
        totalScreenHours: totalH,
        screenHours: math.max(0.0, totalH - focusH),
      );
    });
  }

  int get selectedDayFocusSeconds {
    final date = _dayAtOffset(6 - selectedDayIndex.clamp(0, 6));
    return _dailyFocusSeconds[_dateKey(date)] ?? 0;
  }

  int get todayTotalScreenSeconds =>
      (_dailyTotalScreenMs[_todayKey()] ?? 0) ~/ 1000;

  String formatDurationCompact(int seconds) {
    if (seconds <= 0) return '0m';
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    final s = seconds % 60;
    if (h == 0 && m == 0) return '${s}s';
    if (h == 0) return '${m}m';
    return '${h}h ${m}m';
  }

  String formatHoursCompact(double hours) =>
      formatDurationCompact((hours * 3600).round());

  String get formattedTotalStudyTime =>
      formatDurationCompact(displayedTotalFocusSeconds);

  String get formattedTimer {
    final hrs = (segmentRemainingSeconds ~/ 3600).toString().padLeft(2, '0');
    final mins =
        ((segmentRemainingSeconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final secs = (segmentRemainingSeconds % 60).toString().padLeft(2, '0');
    return hrs == '00' ? '$mins:$secs' : '$hrs:$mins:$secs';
  }

  String get formattedTotalRemaining {
    final rem = totalSessionRemainingSeconds;
    final hrs = rem ~/ 3600;
    final mins = ((rem % 3600) ~/ 60).toString().padLeft(2, '0');
    final secs = (rem % 60).toString().padLeft(2, '0');
    return hrs > 0 ? '$hrs:$mins:$secs' : '$mins:$secs';
  }

  void _configureDefaultPomodoro({int? blockCount}) {
    final count = (blockCount ?? selectedBlockCount).clamp(1, 3);
    selectedBlockCount = count;
    final s = currentStudyBlockMinutes;
    final b = currentBreakBlockMinutes;
    final segs = <PomodoroSegment>[];
    for (int i = 0; i < count; i++) {
      segs.add(PomodoroSegment(isBreak: false, minutes: s));
      if (i < count - 1) {
        segs.add(PomodoroSegment(isBreak: true, minutes: b));
      }
    }
    activeSegments = segs;
    currentSegmentIndex = 0;
    segmentRemainingSeconds = segs.first.totalSeconds;
    sessionStartTime = null;
    activeSegmentStartEpochMs = 0;
    activeSegmentEndEpochMs = 0;
    _sessionRunId = '';
  }

  Future<bool> selectPomodoroBlockCount(int count) async {
    final clamped = count.clamp(1, 3);
    selectedBlockCount = clamped;
    final appliedNow = !hasSessionInProgress;
    if (appliedNow) {
      _configureDefaultPomodoro(blockCount: clamped);
    }
    await _saveUserToDisk();
    _safeNotify();
    return appliedNow;
  }

  void startQuickSprint(int minutes) {
    _stopRunningInternals();
    final mins = minutes.clamp(5, 60);
    activeSegments = [PomodoroSegment(isBreak: false, minutes: mins)];
    currentSegmentIndex = 0;
    segmentRemainingSeconds = mins * 60;
    sessionStartTime = DateTime.now();
    overlayMode = TimerOverlayMode.card;
    currentDestination = AppDestination.dashboard;
    unawaited(toggleTimerRunning());
  }

  Future<void> refreshPermissionsAndScreenTime() async {
    hasUsagePermission = await NativeBridge.hasUsagePermission();
    hasOverlayPermission = await NativeBridge.hasOverlayPermission();
    hasNotificationPermission = await NativeBridge.hasNotificationPermission();
    hasExactAlarmPermission = await NativeBridge.hasExactAlarmPermission();

    try {
      hasAccessibilityPermission = await _blocker.isAccessibilityEnabled();
      await _pushBlockerConfig(enabled: _shouldBlockNow);
      final fg = await _blocker.getLastForeground();
      lastForegroundPackage = fg['package']?.toString() ?? '';
    } catch (_) {
      hasAccessibilityPermission = false;
    }

    if (hasUsagePermission) {
      isScreenTimeLoading = true;
      _safeNotify();
      final days =
          await NativeBridge.getDailyScreenTime(selectedBlockedPackages);
      final weekAgg = <String, int>{};
      for (final d in days) {
        if (d.dateKey.isNotEmpty) {
          _dailyTotalScreenMs[d.dateKey] = d.totalMs;
          _dailyDistractingMs[d.dateKey] = d.distractingMs;
          final dt = DateTime.tryParse(d.dateKey);
          if (dt != null) {
            final wk = _weekKey(dt);
            weekAgg[wk] = (weekAgg[wk] ?? 0) + d.distractingMs;
          }
        }
      }
      weekAgg.forEach((wk, ms) {
        _weeklyDistractingMsHistory[wk] = ms;
      });
      isScreenTimeLoading = false;
    }
    _checkSwordMilestone();
    _scheduleSwordReminder();
    _safeNotify();
  }

  Future<void> requestUsageAccess() => NativeBridge.openUsageSettings();
  Future<void> requestOverlayAccess() => NativeBridge.openOverlaySettings();
  Future<void> requestExactAlarmAccess() =>
      NativeBridge.openExactAlarmSettings();

  Future<void> requestNotificationAccess() async {
    hasNotificationPermission =
        await NativeBridge.requestNotificationPermission();
    _safeNotify();
  }

  Future<void> requestAccessibilityAccess() async {
    try {
      await _blocker.openAccessibilitySettings();
    } catch (_) {}
  }

  Future<void> loadInstalledApps() async {
    if (isLoadingApps) return;
    isLoadingApps = true;
    _safeNotify();
    try {
      installedApps = await NativeBridge.getInstalledApps();
    } catch (_) {}
    isLoadingApps = false;
    _safeNotify();
  }

  Future<bool> toggleBlockedPackage(String pkg) async {
    if (!canEditBlockedApps) return false;
    if (selectedBlockedPackages.contains(pkg)) {
      selectedBlockedPackages.remove(pkg);
    } else {
      selectedBlockedPackages.add(pkg);
    }
    _safeNotify();
    await _saveUserToDisk();
    await _pushBlockerConfig(enabled: false);
    await refreshPermissionsAndScreenTime();
    return true;
  }

  Future<void> reconcileBackgroundTimer() async {
    if (!isTimerRunning ||
        activeSegmentEndEpochMs <= 0 ||
        _handlingSegmentTransition) return;
    _handlingSegmentTransition = true;

    try {
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final today = _todayKey();
      bool completedAny = false;
      int? lastTransitionIdx;
      _TransitionCopy? lastTransitionCopy;
      String runIdAtEntry = _sessionRunId;

      while (isTimerRunning && activeSegmentEndEpochMs > 0) {
        final remMs = activeSegmentEndEpochMs - nowMs;
        if (remMs > 0) {
          final newRemSec = (remMs / 1000).ceil();
          final progressed = math.max(0, segmentRemainingSeconds - newRemSec);
          if (!currentSegment.isBreak && progressed > 0) {
            totalStudySeconds += progressed;
            _dailyFocusSeconds[today] =
                (_dailyFocusSeconds[today] ?? 0) + progressed;
            if ((_dailyFocusSeconds[today] ?? 0) >= 60) {
              _studyDayKeys.add(today);
              _lastActiveStudyDateKey = today;
            }
          }
          segmentRemainingSeconds = newRemSec;
          break;
        } else {
          final finishedIdx = currentSegmentIndex;
          final seg = currentSegment;
          final segDayKey = activeSegmentStartEpochMs > 0
              ? _dateKey(
                  DateTime.fromMillisecondsSinceEpoch(activeSegmentStartEpochMs)
                      .toLocal(),
                )
              : today;
          if (!seg.isBreak) {
            final leftover = math.max(0, segmentRemainingSeconds);
            totalStudySeconds += leftover;
            _dailyFocusSeconds[segDayKey] =
                (_dailyFocusSeconds[segDayKey] ?? 0) + leftover;
            _dailySessions[segDayKey] = (_dailySessions[segDayKey] ?? 0) + 1;
            _studyDayKeys.add(segDayKey);
            if (segDayKey.compareTo(_lastActiveStudyDateKey) > 0) {
              _lastActiveStudyDateKey = segDayKey;
            }
            completedStudyBlocksTotal++;
            completedAny = true;
            if (activeSegmentStartEpochMs > 0) {
              _recordFocusSession(
                startUtc: DateTime.fromMillisecondsSinceEpoch(
                  activeSegmentStartEpochMs,
                  isUtc: true,
                ),
                endUtc: DateTime.fromMillisecondsSinceEpoch(
                  activeSegmentEndEpochMs,
                  isUtc: true,
                ),
                completed: true,
              );
            }
            final violated = activeSegmentStartEpochMs > 0
                ? await NativeBridge.wasBlockedAppOpened(
                    startMs: activeSegmentStartEpochMs,
                    endMs: activeSegmentEndEpochMs,
                    blockedPackages: selectedBlockedPackages,
                  )
                : false;
            if (_dailyCleanFocus[segDayKey] == null) {
              _dailyCleanFocus[segDayKey] = !violated;
            } else if (violated) {
              _dailyCleanFocus[segDayKey] = false;
            }
          }

          lastTransitionIdx = finishedIdx;
          lastTransitionCopy = _transitionCopyAfterSegment(finishedIdx);

          if (currentSegmentIndex + 1 < activeSegments.length) {
            final finishedEnd = activeSegmentEndEpochMs;
            currentSegmentIndex++;
            segmentRemainingSeconds = currentSegment.totalSeconds;
            activeSegmentStartEpochMs = finishedEnd;
            activeSegmentEndEpochMs =
                finishedEnd + currentSegment.totalSeconds * 1000;
          } else {
            if (runIdAtEntry.isNotEmpty) {
              await NativeBridge.firePhaseTransition(
                runId: runIdAtEntry,
                index: finishedIdx,
                kind: lastTransitionCopy.kind,
                title: lastTransitionCopy.title,
                body: lastTransitionCopy.body,
              );
            }
            _stopRunningInternals();
            _configureDefaultPomodoro();
            lastTransitionIdx = null;
            break;
          }
        }
      }

      if (isTimerRunning) {
        if (lastTransitionIdx != null &&
            lastTransitionCopy != null &&
            runIdAtEntry.isNotEmpty) {
          await NativeBridge.firePhaseTransition(
            runId: runIdAtEntry,
            index: lastTransitionIdx,
            kind: lastTransitionCopy.kind,
            title: lastTransitionCopy.title,
            body: lastTransitionCopy.body,
          );
        }
        _startTickerLoop();
        _syncNativeTimerAndOverlay();
      }
      _checkSwordMilestone();
      await _evaluateJourneyProgression(allowModal: true, syncRemote: true);
      _evaluateStreakBreak(canShowDialog: _hasHydratedHistory);
      _scheduleSwordReminder();
      await _saveUserToDisk();
      if (completedAny) unawaited(syncPendingSessions());
      _safeNotify();
    } finally {
      _handlingSegmentTransition = false;
    }
  }

  Future<void> _loadUserFromDisk() async {
    if (_activeUserId.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      hasCompletedOnboarding =
          prefs.getBool(_k('hasCompletedOnboarding')) ?? false;
      onboardingHeardFrom = prefs.getString(_k('onboardingHeardFrom')) ?? '';
      onboardingBirthDob = prefs.getString(_k('onboardingBirthDob')) ?? '';
      onboardingBirthYear = prefs.getInt(_k('onboardingBirthYear')) ?? 2008;
      onboardingExams = prefs.getStringList(_k('onboardingExams')) ?? [];
      onboardingFrequency = prefs.getString(_k('onboardingFrequency')) ?? '';
      onboardingSingleGo = prefs.getString(_k('onboardingSingleGo')) ?? '';
      onboardingDistractions =
          prefs.getStringList(_k('onboardingDistractions')) ?? [];
      onboardingPhoneUsage = prefs.getString(_k('onboardingPhoneUsage')) ?? '';
      dailyGoalHours = prefs.getInt(_k('dailyGoalHours')) ?? 2;
      final planIdx = prefs.getInt(_k('studyPlanIndex')) ?? 1;
      studyPlan = StudyPlanType
          .values[planIdx.clamp(0, StudyPlanType.values.length - 1)];
      selectedBlockCount =
          (prefs.getInt(_k('selectedBlockCount')) ?? 2).clamp(1, 3);
      completedStudyBlocksTotal =
          prefs.getInt(_k('completedStudyBlocksTotal')) ?? 0;
      totalStudySeconds = prefs.getInt(_k('totalStudySeconds')) ?? 0;
      _lastCelebratedSwordLevel =
          prefs.getInt(_k('lastCelebratedSwordLevel')) ?? 0;

      // Journey & Streak persistence
      _studyDayKeys
        ..clear()
        ..addAll(prefs.getStringList(_k('journeyStudyDayKeys')) ?? []);
      _remoteJourneyStudyDays = prefs.getInt(_k('journeyStudyDaysFloor')) ?? 0;
      _journeyLastMilestone = prefs.getInt(_k('journeyLastMilestone')) ?? 0;
      _lastKnownStreak = prefs.getInt(_k('lastKnownStreak')) ?? 0;
      _lastActiveStudyDateKey =
          prefs.getString(_k('lastActiveStudyDateKey')) ?? '';
      _lastStreakBrokenNotifiedKey =
          prefs.getString(_k('lastStreakBrokenNotifiedKey')) ?? '';

      _serverForceExitsLeft = prefs.getInt(_k('serverForceExitsLeft'));
      selectedFocusMusic = prefs.getString(_k('selectedFocusMusic')) ??
          AppConstants.focusMusicTracks.first;
      focusAudioVolume = prefs.getDouble(_k('focusAudioVolume')) ?? 0.65;

      final forceJson = prefs.getString(_k('forceExitLedger'));
      if (forceJson != null) {
        final list = jsonDecode(forceJson) as List<dynamic>;
        _forceExitLedger
          ..clear()
          ..addAll(list.map(
            (e) => ForceExitEntry.fromLocalMap(JsonMap.from(e as Map)),
          ));
      }

      final acctJson = prefs.getString(_k('userAccount'));
      if (acctJson != null) {
        final stored = UserAccount.fromMap(
          JsonMap.from(jsonDecode(acctJson) as Map),
        );
        final diskParent = stored.parentEmail.trim();
        final metaParent = account.parentEmail.trim();
        account = stored.copyWith(
          userId: _activeUserId,
          email: account.email.isNotEmpty ? account.email : stored.email,
          parentEmail: AuthService.isValidEmail(metaParent)
              ? metaParent
              : (AuthService.isValidEmail(diskParent) ? diskParent : ''),
          isSignedIn: true,
        );
      }

      selectedBlockedPackages =
          prefs.getStringList(_k('selectedBlockedPackages_v2')) ?? [];
      await _pushBlockerConfig(enabled: false);

      final settingsJson = prefs.getString(_k('dashboardSettings'));
      if (settingsJson != null) {
        final s = JsonMap.from(jsonDecode(settingsJson) as Map);
        settings = DashboardSettings(
          showStatsBanner: s['showStatsBanner'] as bool? ?? true,
          showWeeklyOverview: s['showWeeklyOverview'] as bool? ?? true,
          showExtraInfo: s['showExtraInfo'] as bool? ?? true,
          enableSystemOverlay: s['enableSystemOverlay'] as bool? ?? true,
        );
      }

      void loadIntMap(String key, StringIntMap target) {
        final raw = prefs.getString(_k(key));
        if (raw == null) return;
        final d = JsonMap.from(jsonDecode(raw) as Map);
        target
          ..clear()
          ..addAll(d.map((k, v) => MapEntry(k, (v as num).toInt())));
      }

      loadIntMap('dailyFocusSeconds', _dailyFocusSeconds);
      loadIntMap('dailySessions', _dailySessions);
      loadIntMap('weeklyDistractingMsHistory', _weeklyDistractingMsHistory);

      final cleanJson = prefs.getString(_k('dailyCleanFocus'));
      if (cleanJson != null) {
        final d = JsonMap.from(jsonDecode(cleanJson) as Map);
        _dailyCleanFocus
          ..clear()
          ..addAll(d.map((k, v) => MapEntry(k, v as bool)));
      }
      final ledgerJson = prefs.getString(_k('focusSessionLedger'));
      if (ledgerJson != null) {
        final d = jsonDecode(ledgerJson) as List<dynamic>;
        _sessionLedger
          ..clear()
          ..addAll(d.map((e) =>
              FocusSessionEntry.fromLocalMap(JsonMap.from(e as Map))));
      }
      _syncDailyStatsFromLocalLedger();

      final tasksJson = prefs.getString(_k('studyTasks'));
      if (tasksJson != null) {
        final d = jsonDecode(tasksJson) as List<dynamic>;
        tasks
          ..clear()
          ..addAll(d.map((e) {
            final m = JsonMap.from(e as Map);
            return StudyTask(
              id: m['id'] as String,
              title: m['title'] as String,
              isCompleted: m['isCompleted'] as bool? ?? false,
            );
          }));
      }
      final lecJson = prefs.getString(_k('savedLectures'));
      if (lecJson != null) {
        final d = jsonDecode(lecJson) as List<dynamic>;
        lectures
          ..clear()
          ..addAll(d.map((e) {
            final m = JsonMap.from(e as Map);
            return SavedLecture(
              id: m['id'] as String,
              link: m['link'] as String? ?? '',
              title: m['title'] as String? ?? 'Study Video',
              subject: m['subject'] as String? ?? '',
              thumbnailUrl: m['thumbnailUrl'] as String? ?? '',
              description: m['description'] as String? ?? '',
              lastPositionSeconds:
                  (m['lastPositionSeconds'] as num?)?.toInt() ?? 0,
            );
          }));
      }

      final segsJson = prefs.getString(_k('activeSegments'));
      if (segsJson != null) {
        final d = jsonDecode(segsJson) as List<dynamic>;
        activeSegments = d
            .map((e) => PomodoroSegment.fromMap(JsonMap.from(e as Map)))
            .toList();
      }
      if (activeSegments.isEmpty) {
        _configureDefaultPomodoro(blockCount: selectedBlockCount);
      } else {
        currentSegmentIndex = (prefs.getInt(_k('currentSegmentIndex')) ?? 0)
            .clamp(0, activeSegments.length - 1);
        segmentRemainingSeconds = prefs.getInt(_k('segmentRemainingSeconds')) ??
            currentSegment.totalSeconds;
      }
      isTimerRunning = prefs.getBool(_k('isTimerRunning')) ?? false;
      activeSegmentStartEpochMs =
          prefs.getInt(_k('activeSegmentStartEpochMs')) ?? 0;
      activeSegmentEndEpochMs =
          prefs.getInt(_k('activeSegmentEndEpochMs')) ?? 0;
      _sessionRunId = prefs.getString(_k('sessionRunId')) ?? '';

      if (_lastCelebratedSwordLevel <= 0) {
        _checkSwordMilestone(seedOnly: true);
      }

      if (isTimerRunning) {
        await reconcileBackgroundTimer();
      }
    } catch (_) {
      _configureDefaultPomodoro(blockCount: selectedBlockCount);
    }
  }

  Future<void> _saveUserToDisk() async {
    if (_activeUserId.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_k('hasCompletedOnboarding'), hasCompletedOnboarding);
      await prefs.setString(_k('userAccount'), jsonEncode(account.toMap()));
      await prefs.setString(_k('onboardingHeardFrom'), onboardingHeardFrom);
      await prefs.setString(_k('onboardingBirthDob'), onboardingBirthDob);
      await prefs.setInt(_k('onboardingBirthYear'), onboardingBirthYear);
      await prefs.setStringList(_k('onboardingExams'), onboardingExams);
      await prefs.setString(_k('onboardingFrequency'), onboardingFrequency);
      await prefs.setString(_k('onboardingSingleGo'), onboardingSingleGo);
      await prefs.setStringList(
          _k('onboardingDistractions'), onboardingDistractions);
      await prefs.setString(_k('onboardingPhoneUsage'), onboardingPhoneUsage);
      await prefs.setInt(_k('dailyGoalHours'), dailyGoalHours);
      await prefs.setInt(_k('studyPlanIndex'), studyPlan.index);
      await prefs.setInt(_k('selectedBlockCount'), selectedBlockCount);
      await prefs.setInt(
          _k('completedStudyBlocksTotal'), completedStudyBlocksTotal);
      await prefs.setInt(_k('totalStudySeconds'), totalStudySeconds);
      await prefs.setInt(
          _k('lastCelebratedSwordLevel'), _lastCelebratedSwordLevel);

      await prefs.setStringList(
        _k('journeyStudyDayKeys'),
        _studyDayKeys.toList()..sort(),
      );
      await prefs.setInt(_k('journeyStudyDaysFloor'), journeyStudyDays);
      await prefs.setInt(_k('journeyLastMilestone'), _journeyLastMilestone);
      await prefs.setInt(_k('lastKnownStreak'), _lastKnownStreak);
      await prefs.setString(
          _k('lastActiveStudyDateKey'), _lastActiveStudyDateKey);
      await prefs.setString(
          _k('lastStreakBrokenNotifiedKey'), _lastStreakBrokenNotifiedKey);

      if (_serverForceExitsLeft != null) {
        await prefs.setInt(_k('serverForceExitsLeft'), _serverForceExitsLeft!);
      }
      await prefs.setString(
        _k('forceExitLedger'),
        jsonEncode(_forceExitLedger.map((e) => e.toLocalMap()).toList()),
      );
      await prefs.setString(_k('selectedFocusMusic'), selectedFocusMusic);
      await prefs.setDouble(_k('focusAudioVolume'), focusAudioVolume);
      await prefs.setStringList(
          _k('selectedBlockedPackages_v2'), selectedBlockedPackages);
      await prefs.setString(
        _k('dashboardSettings'),
        jsonEncode({
          'showStatsBanner': settings.showStatsBanner,
          'showWeeklyOverview': settings.showWeeklyOverview,
          'showExtraInfo': settings.showExtraInfo,
          'enableSystemOverlay': settings.enableSystemOverlay,
        }),
      );
      await prefs.setString(
          _k('dailyFocusSeconds'), jsonEncode(_dailyFocusSeconds));
      await prefs.setString(_k('dailySessions'), jsonEncode(_dailySessions));
      await prefs.setString(
          _k('dailyCleanFocus'), jsonEncode(_dailyCleanFocus));
      await prefs.setString(_k('weeklyDistractingMsHistory'),
          jsonEncode(_weeklyDistractingMsHistory));
      await prefs.setString(
        _k('focusSessionLedger'),
        jsonEncode(_sessionLedger.map((e) => e.toLocalMap()).toList()),
      );
      await prefs.setString(
        _k('studyTasks'),
        jsonEncode(tasks
            .map((t) =>
                {'id': t.id, 'title': t.title, 'isCompleted': t.isCompleted})
            .toList()),
      );
      await prefs.setString(
        _k('savedLectures'),
        jsonEncode(lectures
            .map((l) => {
                  'id': l.id,
                  'link': l.link,
                  'title': l.title,
                  'subject': l.subject,
                  'thumbnailUrl': l.thumbnailUrl,
                  'description': l.description,
                  'lastPositionSeconds': l.lastPositionSeconds,
                })
            .toList()),
      );
      await prefs.setString(
        _k('activeSegments'),
        jsonEncode(activeSegments.map((s) => s.toMap()).toList()),
      );
      await prefs.setInt(_k('currentSegmentIndex'), currentSegmentIndex);
      await prefs.setInt(
          _k('segmentRemainingSeconds'), segmentRemainingSeconds);
      await prefs.setBool(_k('isTimerRunning'), isTimerRunning);
      await prefs.setInt(
          _k('activeSegmentStartEpochMs'), activeSegmentStartEpochMs);
      await prefs.setInt(
          _k('activeSegmentEndEpochMs'), activeSegmentEndEpochMs);
      await prefs.setString(_k('sessionRunId'), _sessionRunId);
    } catch (_) {}
  }

  void _syncNativeTimerAndOverlay() {
    unawaited(_pushBlockerConfig(enabled: _shouldBlockNow));
    if (!isTimerRunning || activeSegmentEndEpochMs <= 0) {
      NativeBridge.stopTimerService();
      NativeBridge.hideOverlay();
      NativeBridge.cancelSessionAlarms();
      return;
    }
    final segTotal = currentSegment.totalSeconds;
    final totalPlanned = totalSessionPlannedSeconds;
    final elapsedBefore = sessionElapsedBeforeCurrentSegmentSeconds;

    NativeBridge.startTimerService(
      endEpochMs: activeSegmentEndEpochMs,
      label: currentPhaseLabel,
      isBreak: currentSegment.isBreak,
      segTotalSec: segTotal,
      sessionTotalSec: totalPlanned,
      sessionElapsedBeforeSec: elapsedBefore,
    );
    unawaited(NativeBridge.scheduleSessionAlarms(_buildPhaseScheduleJson()));

    if (settings.enableSystemOverlay && hasOverlayPermission) {
      NativeBridge.showOverlay(
        endEpochMs: activeSegmentEndEpochMs,
        isBreak: currentSegment.isBreak,
        segTotalSec: segTotal,
        sessionTotalSec: totalPlanned,
        sessionElapsedBeforeSec: elapsedBefore,
      );
    }
  }

  void _stopRunningInternals() {
    _ticker?.cancel();
    isTimerRunning = false;
    activeSegmentStartEpochMs = 0;
    activeSegmentEndEpochMs = 0;
    _sessionRunId = '';
    _handlingSegmentTransition = false;
    unawaited(_pushBlockerConfig(enabled: false));
    NativeBridge.cancelSessionAlarms();
    NativeBridge.stopTimerService();
    NativeBridge.hideOverlay();
  }

  void _startTickerLoop() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (!isTimerRunning || _handlingSegmentTransition) return;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final remMs = activeSegmentEndEpochMs - nowMs;
      final newRemSec = math.max(0, (remMs / 1000).ceil());
      final delta = math.max(0, segmentRemainingSeconds - newRemSec);

      if (delta <= 0 && remMs > 0) return;

      final today = _todayKey();
      if (!currentSegment.isBreak && delta > 0) {
        totalStudySeconds += delta;
        _dailyFocusSeconds[today] = (_dailyFocusSeconds[today] ?? 0) + delta;
        if ((_dailyFocusSeconds[today] ?? 0) >= 60 &&
            !_studyDayKeys.contains(today)) {
          _studyDayKeys.add(today);
          _lastActiveStudyDateKey = today;
          _evaluateStreakBreak(canShowDialog: false);
          unawaited(
              _evaluateJourneyProgression(allowModal: true, syncRemote: true));
        }
        _checkSwordMilestone();
      }
      segmentRemainingSeconds = newRemSec;

      if (remMs <= 0) {
        _handlingSegmentTransition = true;
        try {
          final finishedIdx = currentSegmentIndex;
          final copy = _transitionCopyAfterSegment(finishedIdx);
          final runId = _sessionRunId;

          if (!currentSegment.isBreak) {
            _dailySessions[today] = (_dailySessions[today] ?? 0) + 1;
            _studyDayKeys.add(today);
            _lastActiveStudyDateKey = today;
            completedStudyBlocksTotal++;
            if (activeSegmentStartEpochMs > 0) {
              _recordFocusSession(
                startUtc: DateTime.fromMillisecondsSinceEpoch(
                  activeSegmentStartEpochMs,
                  isUtc: true,
                ),
                endUtc: DateTime.fromMillisecondsSinceEpoch(
                  activeSegmentEndEpochMs,
                  isUtc: true,
                ),
                completed: true,
              );
            }
            final violated = activeSegmentStartEpochMs > 0
                ? await NativeBridge.wasBlockedAppOpened(
                    startMs: activeSegmentStartEpochMs,
                    endMs: activeSegmentEndEpochMs,
                    blockedPackages: selectedBlockedPackages,
                  )
                : false;
            if (_dailyCleanFocus[today] == null) {
              _dailyCleanFocus[today] = !violated;
            } else if (violated) {
              _dailyCleanFocus[today] = false;
            }
            _checkSwordMilestone();
            await _evaluateJourneyProgression(
              allowModal: true,
              syncRemote: true,
            );
            _evaluateStreakBreak(canShowDialog: false);
            _scheduleSwordReminder();
            unawaited(syncPendingSessions());
          }

          if (runId.isNotEmpty) {
            await NativeBridge.firePhaseTransition(
              runId: runId,
              index: finishedIdx,
              kind: copy.kind,
              title: copy.title,
              body: copy.body,
            );
          }

          if (currentSegmentIndex + 1 < activeSegments.length) {
            currentSegmentIndex++;
            segmentRemainingSeconds = currentSegment.totalSeconds;
            activeSegmentStartEpochMs = nowMs;
            activeSegmentEndEpochMs =
                nowMs + currentSegment.totalSeconds * 1000;
            _syncNativeTimerAndOverlay();
          } else {
            _stopRunningInternals();
            _configureDefaultPomodoro();
            await _saveUserToDisk();
            await refreshPermissionsAndScreenTime();
            _safeNotify();
            return;
          }
        } finally {
          _handlingSegmentTransition = false;
        }
      }

      _unsavedTicks += delta;
      if (_unsavedTicks >= 5) {
        _unsavedTicks = 0;
        _saveUserToDisk();
      }
      _safeNotify();
    });
  }

  Future<void> toggleTimerRunning() async {
    if (isTimerRunning) {
      if (!currentSegment.isBreak && activeSegmentStartEpochMs > 0) {
        _recordFocusSession(
          startUtc: DateTime.fromMillisecondsSinceEpoch(
            activeSegmentStartEpochMs,
            isUtc: true,
          ),
          endUtc: DateTime.now().toUtc(),
          completed: false,
        );
        unawaited(syncPendingSessions());
      }
      _stopRunningInternals();
      await _saveUserToDisk();
      _safeNotify();
      return;
    }

    hasNotificationPermission =
        await NativeBridge.requestNotificationPermission();
    hasExactAlarmPermission = await NativeBridge.hasExactAlarmPermission();

    if (overlayMode == TimerOverlayMode.hidden ||
        overlayMode == TimerOverlayMode.pill) {
      overlayMode = TimerOverlayMode.card;
    }
    if (segmentRemainingSeconds <= 0 || activeSegments.isEmpty) {
      _configureDefaultPomodoro();
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    sessionStartTime ??= DateTime.now();
    activeSegmentStartEpochMs = nowMs;
    activeSegmentEndEpochMs = nowMs + (segmentRemainingSeconds * 1000);
    _sessionRunId = AuthService.generateUuidV4();
    isTimerRunning = true;

    if (selectedFocusMusic != 'Silent Mode' && !isFocusMusicPlaying) {
      isFocusMusicPlaying = true;
      unawaited(NativeBridge.playFocusAudio(
          track: selectedFocusMusic, volume: focusAudioVolume));
    }

    _syncNativeTimerAndOverlay();
    _startTickerLoop();
    await _saveUserToDisk();
    _safeNotify();
  }

  void addTwoMinutes() {
    segmentRemainingSeconds += 120;
    if (isTimerRunning && activeSegmentEndEpochMs > 0) {
      activeSegmentEndEpochMs += 120000;
      _sessionRunId = AuthService.generateUuidV4();
      _syncNativeTimerAndOverlay();
    }
    _saveUserToDisk();
    _safeNotify();
  }

  void completeEmergencyStop() {
    if (!currentSegment.isBreak && activeSegmentStartEpochMs > 0) {
      _recordFocusSession(
        startUtc: DateTime.fromMillisecondsSinceEpoch(
          activeSegmentStartEpochMs,
          isUtc: true,
        ),
        endUtc: DateTime.now().toUtc(),
        completed: false,
      );
      unawaited(syncPendingSessions());
    }
    _stopRunningInternals();
    unawaited(NativeBridge.stopFocusAudio());
    isFocusMusicPlaying = false;
    _configureDefaultPomodoro();
    overlayMode = TimerOverlayMode.pill;
    _saveUserToDisk();
    _safeNotify();
  }

  Future<void> resetAllProgress() async {
    _stopRunningInternals();
    unawaited(NativeBridge.stopFocusAudio());
    isFocusMusicPlaying = false;
    completedStudyBlocksTotal = 0;
    totalStudySeconds = 0;
    _lastCelebratedSwordLevel = 1;
    pendingSwordCelebration = null;
    _studyDayKeys.clear();
    _remoteJourneyStudyDays = 0;
    _journeyLastMilestone = 0;
    pendingJourneyPromotion = null;
    _lastKnownStreak = 0;
    _lastActiveStudyDateKey = '';
    _lastStreakBrokenNotifiedKey = '';
    pendingStreakBrokenDialog = false;
    brokenStreakPreviousCount = 0;
    _dailyFocusSeconds.clear();
    _dailySessions.clear();
    _dailyCleanFocus.clear();
    _weeklyDistractingMsHistory.clear();
    _weeklyPercentiles.clear();
    tasks.clear();
    lectures.clear();
    _configureDefaultPomodoro();
    await _saveUserToDisk();
    _scheduleSwordReminder();
    _safeNotify();
  }

  void setDestination(AppDestination dest) {
    currentDestination = dest;
    _safeNotify();
  }

  void selectDay(int index) {
    selectedDayIndex = index.clamp(0, 6);
    _safeNotify();
  }

  void updateSettings(DashboardSettings updated) {
    settings = updated;
    if (!updated.enableSystemOverlay) {
      NativeBridge.hideOverlay();
    } else if (isTimerRunning && hasOverlayPermission) {
      _syncNativeTimerAndOverlay();
    } else if (isTimerRunning) {
      unawaited(NativeBridge.scheduleSessionAlarms(_buildPhaseScheduleJson()));
    }
    _saveUserToDisk();
    _safeNotify();
  }

  void setOverlayMode(TimerOverlayMode mode) {
    overlayMode = mode;
    _safeNotify();
  }

  void toggleFocusMusic() {
    if (selectedFocusMusic == 'Silent Mode') {
      selectedFocusMusic = 'Brown Noise';
    }
    isFocusMusicPlaying = !isFocusMusicPlaying;
    if (isFocusMusicPlaying) {
      unawaited(NativeBridge.playFocusAudio(
          track: selectedFocusMusic, volume: focusAudioVolume));
    } else {
      unawaited(NativeBridge.stopFocusAudio());
    }
    _safeNotify();
  }

  void selectFocusMusic(String track) {
    selectedFocusMusic = track;
    if (track == 'Silent Mode') {
      isFocusMusicPlaying = false;
      unawaited(NativeBridge.stopFocusAudio());
    } else {
      isFocusMusicPlaying = true;
      unawaited(NativeBridge.playFocusAudio(
          track: track, volume: focusAudioVolume));
    }
    _saveUserToDisk();
    _safeNotify();
  }

  void setFocusAudioVolume(double vol) {
    focusAudioVolume = vol.clamp(0.0, 1.0).toDouble();
    unawaited(NativeBridge.setFocusAudioVolume(focusAudioVolume));
    _saveUserToDisk();
    _safeNotify();
  }

  void toggleTask(String id) {
    final idx = tasks.indexWhere((t) => t.id == id);
    if (idx != -1) {
      tasks[idx].isCompleted = !tasks[idx].isCompleted;
      _saveUserToDisk();
      _safeNotify();
    }
  }

  void addTask(String title) {
    if (title.trim().isEmpty) return;
    tasks.add(StudyTask(
      id: AuthService.generateUuidV4(),
      title: title.trim(),
    ));
    _saveUserToDisk();
    _safeNotify();
  }

  void editTask(String id, String newTitle) {
    if (newTitle.trim().isEmpty) return;
    final idx = tasks.indexWhere((t) => t.id == id);
    if (idx != -1) {
      tasks[idx] = StudyTask(
        id: tasks[idx].id,
        title: newTitle.trim(),
        isCompleted: tasks[idx].isCompleted,
      );
      _saveUserToDisk();
      _safeNotify();
    }
  }

  void deleteTask(String id) {
    tasks.removeWhere((t) => t.id == id);
    _saveUserToDisk();
    _safeNotify();
  }

  void addLecture({
    required String link,
    String title = '',
    String subject = '',
    String thumbnailUrl = '',
    String description = '',
  }) {
    final cleanLink = link.trim();
    if (cleanLink.isEmpty) return;
    lectures.add(SavedLecture(
      id: AuthService.generateUuidV4(),
      link: cleanLink,
      title: title.trim().isNotEmpty ? title.trim() : cleanLink,
      subject: subject.trim(),
      thumbnailUrl: thumbnailUrl.trim(),
      description: description.trim(),
      lastPositionSeconds: 0,
    ));
    _saveUserToDisk();
    _safeNotify();
  }

  void updateLectureProgress(
    String id,
    int positionSeconds, {
    String? description,
  }) {
    final idx = lectures.indexWhere((l) => l.id == id);
    if (idx == -1) return;
    final safePos = positionSeconds < 0 ? 0 : positionSeconds;
    lectures[idx] = lectures[idx].copyWith(
      lastPositionSeconds: safePos,
      description: description != null && description.trim().isNotEmpty
          ? description.trim()
          : lectures[idx].description,
    );
    _saveUserToDisk();
    _safeNotify();
  }

  void deleteLecture(String id) {
    lectures.removeWhere((l) => l.id == id);
    _saveUserToDisk();
    _safeNotify();
  }

  @override
  void dispose() {
    _disposed = true;
    _authSub?.cancel();
    _ticker?.cancel();
    unawaited(NativeBridge.stopFocusAudio());
    super.dispose();
  }
}

class AppStateScope extends InheritedNotifier<AppState> {
  const AppStateScope({
    super.key,
    required AppState notifier,
    required super.child,
  }) : super(notifier: notifier);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppStateScope>();
    assert(scope != null, 'AppStateScope not found');
    return scope!.notifier!;
  }
}
