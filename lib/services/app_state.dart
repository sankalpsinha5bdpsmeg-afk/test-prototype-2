import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/features/blocker/data/blocker_platform.dart';
import 'package:riodart/models/study_models.dart';
import 'package:riodart/services/auth_service.dart';
import 'package:riodart/services/native_bridge.dart';
import 'package:riodart/services/sword_engine.dart';

enum AppDestination { dashboard, idnfls, youtube, leaderboard, settings }

enum TimerOverlayMode { hidden, pill, card, fullscreen }

enum StudyPlanType { focusBuilder, focusDeveloper, focusAchiever }

extension StudyPlanInfo on StudyPlanType {
  String get displayName {
    switch (this) {
      case StudyPlanType.focusBuilder:
        return 'Focus Builder';
      case StudyPlanType.focusDeveloper:
        return 'Focus Developer';
      case StudyPlanType.focusAchiever:
        return 'Focus Achiever';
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
    }
  }

  int get baseBreakMinutes {
    switch (this) {
      case StudyPlanType.focusBuilder:
        return 5;
      case StudyPlanType.focusDeveloper:
        return 5;
      case StudyPlanType.focusAchiever:
        return 10;
    }
  }
}

class PomodoroSegment {
  final bool isBreak;
  final int minutes;

  const PomodoroSegment({required this.isBreak, required this.minutes});

  int get totalSeconds => minutes * 60;

  Map<String, dynamic> toMap() => {'isBreak': isBreak, 'minutes': minutes};

  factory PomodoroSegment.fromMap(Map<String, dynamic> m) => PomodoroSegment(
        isBreak: m['isBreak'] as bool? ?? false,
        minutes: (m['minutes'] as num?)?.toInt() ?? 25,
      );
}

class PomodoroPresetOption {
  final int blockCount;
  final int totalMinutes;
  final String formulaLabel;

  const PomodoroPresetOption({
    required this.blockCount,
    required this.totalMinutes,
    required this.formulaLabel,
  });
}

class SavedLecture {
  final String id;
  final String link;
  final String title;
  final String subject;

  const SavedLecture({
    required this.id,
    required this.link,
    required this.title,
    required this.subject,
  });
}

class AppState extends ChangeNotifier {
  final Completer<void> _initCompleter = Completer<void>();
  final BlockerPlatform _blocker = BlockerPlatform();
  bool _disposed = false;
  bool _handlingSegmentTransition = false;

  Future<void> get initializedFuture => _initCompleter.future;

  AppState() {
    Future<void>.microtask(_loadFromDisk);
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  bool isDarkMode = true;
  AppDestination currentDestination = AppDestination.dashboard;

  // Onboarding & Account
  bool hasCompletedOnboarding = false;
  UserAccount account = const UserAccount();
  String onboardingHeardFrom = '';
  String onboardingBirthDob = '';
  List<String> onboardingExams = [];
  String onboardingFrequency = '';
  String onboardingSingleGo = '';
  List<String> onboardingDistractions = [];
  String onboardingPhoneUsage = '';
  String onboardingBestStudyTime = '';
  int dailyGoalHours = 2;
  StudyPlanType studyPlan = StudyPlanType.focusAchiever;

  // Study progression & stats (starts at 0)
  int totalStudySeconds = 0;
  int completedStudyBlocksTotal = 0;
  int selectedDayIndex = 6;
  DashboardSettings settings = const DashboardSettings();

  final Map<String, int> _dailyFocusSeconds = {};
  final Map<String, int> _dailySessions = {};
  final Map<String, bool> _dailyCleanFocus = {};
  final Map<String, int> _dailyTotalScreenMs = {};
  final Map<String, int> _dailyDistractingMs = {};

  // Native permissions, blocker & installed apps
  bool hasUsagePermission = false;
  bool hasOverlayPermission = false;
  bool hasAccessibilityPermission = false;
  String lastForegroundPackage = '';
  bool isScreenTimeLoading = false;
  bool isLoadingApps = false;
  List<String> selectedBlockedPackages =
      List<String>.from(AppConstants.commonDistractingPackages);
  List<InstalledAppEntry> installedApps = [];

  // Background-safe Pomodoro state
  TimerOverlayMode overlayMode = TimerOverlayMode.pill;
  bool isTimerRunning = false;
  List<PomodoroSegment> activeSegments = const [
    PomodoroSegment(isBreak: false, minutes: 40),
  ];
  int currentSegmentIndex = 0;
  int segmentRemainingSeconds = 40 * 60;
  DateTime? sessionStartTime;
  int activeSegmentStartEpochMs = 0;
  int activeSegmentEndEpochMs = 0;
  int _unsavedTicks = 0;
  Timer? _ticker;

  // Music & student-created lists
  String selectedFocusMusic = AppConstants.focusMusicTracks.first;
  bool isFocusMusicPlaying = false;
  final List<StudyTask> tasks = [];
  final List<SavedLecture> lectures = [];

  // Leaderboard activates once multi-user backend joins
  final bool isLeaderboardActive = false;

  static const _dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  String _dateKey(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  String _todayKey() => _dateKey(DateTime.now());

  bool get _shouldBlockNow => isTimerRunning && !currentSegment.isBreak;

  Future<void> _pushBlockerConfig({required bool enabled}) async {
    try {
      await _blocker.setBlockedPackages(
        List<String>.from(selectedBlockedPackages),
      );
      await _blocker.setBlockingEnabled(enabled);
    } catch (_) {}
  }

  int get currentStudyBlockMinutes {
    final bonusSteps = completedStudyBlocksTotal ~/ 3;
    return (studyPlan.baseStudyMinutes + bonusSteps * 5).clamp(15, 60);
  }

  int get currentBreakBlockMinutes =>
      currentStudyBlockMinutes >= 35 ? 10 : studyPlan.baseBreakMinutes;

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
        formulaLabel: parts.join('+'),
      );
    });
  }

  PomodoroSegment get currentSegment =>
      activeSegments[currentSegmentIndex.clamp(0, activeSegments.length - 1)];

  int get totalSessionPlannedSeconds =>
      activeSegments.fold(0, (acc, seg) => acc + seg.totalSeconds);

  int get totalSessionRemainingSeconds {
    int sum = segmentRemainingSeconds;
    for (int i = currentSegmentIndex + 1; i < activeSegments.length; i++) {
      sum += activeSegments[i].totalSeconds;
    }
    return sum;
  }

  int get sessionEndEpochMs {
    if (isTimerRunning && activeSegmentEndEpochMs > 0) {
      return activeSegmentEndEpochMs;
    }
    return DateTime.now().millisecondsSinceEpoch +
        (segmentRemainingSeconds * 1000);
  }

  double get overallTimelineProgress {
    final total = totalSessionPlannedSeconds;
    if (total <= 0) return 0.0;
    return ((total - totalSessionRemainingSeconds) / total).clamp(0.0, 1.0);
  }

  double get timerProgress {
    final total = currentSegment.totalSeconds;
    if (total <= 0) return 0.0;
    return (segmentRemainingSeconds / total).clamp(0.0, 1.0);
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
    if (currentSegment.isBreak) {
      return 'Break · ${currentSegment.minutes}m';
    }
    return totalStudies > 1
        ? 'Study $studyIndex/$totalStudies'
        : (isTimerRunning ? 'Focusing' : studyPlan.displayName);
  }

  int get totalStudyMinutes => totalStudySeconds ~/ 60;

  double get totalStudyHours => totalStudySeconds / 3600.0;

  bool get hasAnyFocusData =>
      totalStudySeconds > 0 || _dailyTotalScreenMs.values.any((ms) => ms > 0);

  int get totalCompletedSessions =>
      _dailySessions.values.fold(0, (a, b) => a + b);

  int get daysWithTwoPlusSessions =>
      _dailySessions.values.where((c) => c >= 2).length;

  int get currentStreak => _computeCurrentStreak(DateTime.now());

  int get bestFocusStreak => _computeBestStreak(
        _dailySessions.keys
            .where((k) =>
                (_dailySessions[k] ?? 0) > 0 ||
                (_dailyFocusSeconds[k] ?? 0) >= 60)
            .toSet(),
      );

  int get violationFreeStreak => _computeBestStreak(
        _dailyCleanFocus.entries
            .where((e) => e.value && (_dailySessions[e.key] ?? 0) > 0)
            .map((e) => e.key)
            .toSet(),
      );

  int get activeDaysLast30 {
    final now = DateTime.now();
    int count = 0;
    for (int i = 0; i < 30; i++) {
      final k = _dateKey(now.subtract(Duration(days: i)));
      if ((_dailyFocusSeconds[k] ?? 0) >= 60 || (_dailySessions[k] ?? 0) > 0) {
        count++;
      }
    }
    return count;
  }

  int get consecutiveWeeksUnder10h {
    if (!hasUsagePermission) return 0;
    final now = DateTime.now();
    int weeks = 0;
    for (int w = 0; w < 4; w++) {
      int sumMs = 0;
      int daysWithData = 0;
      for (int d = 0; d < 7; d++) {
        final k = _dateKey(now.subtract(Duration(days: w * 7 + d)));
        if (_dailyTotalScreenMs.containsKey(k)) daysWithData++;
        sumMs += _dailyDistractingMs[k] ?? 0;
      }
      if (daysWithData >= 5 && sumMs < 10 * 3600 * 1000) {
        weeks++;
      } else {
        break;
      }
    }
    return weeks;
  }

  int get totalXp {
    final dailyGoalSecs = dailyGoalHours * 3600;
    int goalsMet = 0;
    int threeBonus = 0;
    for (final k in {..._dailyFocusSeconds.keys, ..._dailySessions.keys}) {
      if ((_dailyFocusSeconds[k] ?? 0) >= dailyGoalSecs) goalsMet++;
      if ((_dailySessions[k] ?? 0) >= 3) threeBonus++;
    }
    final sevenMilestones = bestFocusStreak ~/ 7;
    final thirtyMilestones = bestFocusStreak ~/ 30;
    return SwordEngine.computeXp(
      totalCompletedSessions: totalCompletedSessions,
      dailyGoalsMetCount: goalsMet,
      threeSessionBonusDays: threeBonus,
      sevenDayMilestones: sevenMilestones,
      thirtyDayMilestones: thirtyMilestones,
    );
  }

  SwordEvaluation get swordEvaluation => SwordEngine.evaluate(
        totalFocusHours: totalStudyHours,
        daysWithTwoPlusSessions: daysWithTwoPlusSessions,
        bestFocusStreak: bestFocusStreak,
        currentFocusStreak: currentStreak,
        bestCleanFocusStreak: violationFreeStreak,
        consecutiveWeeksUnder10hDistracting: consecutiveWeeksUnder10h,
        activeDaysLast30: activeDaysLast30,
        totalXp: totalXp,
        hasUsagePermission: hasUsagePermission,
      );

  int _computeCurrentStreak(DateTime now) {
    int streak = 0;
    for (int i = 0; i < 365; i++) {
      final k = _dateKey(now.subtract(Duration(days: i)));
      final active =
          (_dailyFocusSeconds[k] ?? 0) >= 60 || (_dailySessions[k] ?? 0) > 0;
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
    if (keys.isEmpty) return 0;
    final dates = keys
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
    final now = DateTime.now();
    return List.generate(7, (i) {
      final date = now.subtract(Duration(days: 6 - i));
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

  List<PerformancePoint> get performanceData {
    final now = DateTime.now();
    return List.generate(20, (i) {
      final date = now.subtract(Duration(days: 19 - i));
      final key = _dateKey(date);
      final focusH = (_dailyFocusSeconds[key] ?? 0) / 3600.0;
      final totalH = (_dailyTotalScreenMs[key] ?? 0) / 3600000.0;
      return PerformancePoint(
        dateKey: key,
        label: '${date.day}',
        focusHours: focusH,
        totalScreenHours: totalH,
        // Screen time (in graph) = Total screen time - Focus time
        screenHours: math.max(0.0, totalH - focusH),
      );
    });
  }

  DayStudyStats get selectedDay =>
      weeklyStats[selectedDayIndex.clamp(0, weeklyStats.length - 1)];

  int get selectedDayFocusSeconds {
    final date = DateTime.now()
        .subtract(Duration(days: 6 - selectedDayIndex.clamp(0, 6)));
    return _dailyFocusSeconds[_dateKey(date)] ?? 0;
  }

  String get selectedDayFocusFormatted =>
      formatDurationCompact(selectedDayFocusSeconds);

  String formatDurationCompact(int seconds) {
    if (seconds <= 0) return '0h 0m';
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    final s = seconds % 60;
    if (h == 0 && m == 0) return '${s}s';
    if (h == 0) return '${m}m';
    return '${h}h ${m}m';
  }

  String formatHoursCompact(double hours) {
    return formatDurationCompact((hours * 3600).round());
  }

  String get formattedTotalStudyTime =>
      formatDurationCompact(totalStudySeconds);

  String get formattedTimer {
    final hrs = (segmentRemainingSeconds ~/ 3600).toString().padLeft(2, '0');
    final mins =
        ((segmentRemainingSeconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final secs = (segmentRemainingSeconds % 60).toString().padLeft(2, '0');
    return '$hrs:$mins:$secs';
  }

  void _configureDefaultPomodoro({int blockCount = 1}) {
    final s = currentStudyBlockMinutes;
    final b = currentBreakBlockMinutes;
    final segs = <PomodoroSegment>[];
    for (int i = 0; i < blockCount; i++) {
      segs.add(PomodoroSegment(isBreak: false, minutes: s));
      if (i < blockCount - 1) {
        segs.add(PomodoroSegment(isBreak: true, minutes: b));
      }
    }
    activeSegments = segs;
    currentSegmentIndex = 0;
    segmentRemainingSeconds = segs.first.totalSeconds;
    sessionStartTime = null;
    activeSegmentStartEpochMs = 0;
    activeSegmentEndEpochMs = 0;
  }

  void selectPomodoroBlockCount(int count) {
    _stopRunningInternals();
    _configureDefaultPomodoro(blockCount: count.clamp(1, 3));
    _saveToDisk();
    _safeNotify();
  }

  void selectCustomShortPomodoro(int minutes) {
    _stopRunningInternals();
    final clamped = minutes.clamp(15, currentStudyBlockMinutes);
    activeSegments = [PomodoroSegment(isBreak: false, minutes: clamped)];
    currentSegmentIndex = 0;
    segmentRemainingSeconds = clamped * 60;
    sessionStartTime = null;
    activeSegmentStartEpochMs = 0;
    activeSegmentEndEpochMs = 0;
    _saveToDisk();
    _safeNotify();
  }

  void setStudyPlan(StudyPlanType plan) {
    studyPlan = plan;
    if (!isTimerRunning) _configureDefaultPomodoro(blockCount: 1);
    _saveToDisk();
    _safeNotify();
  }

  Future<void> completeOnboarding({
    required String heardFrom,
    required String birthDob,
    required List<String> exams,
    required String studyFrequency,
    required String singleGoDuration,
    required List<String> distractions,
    required String phoneUsage,
    required String bestStudyTime,
    required int dailyStudyHours,
    required StudyPlanType plan,
    UserAccount? signedInAccount,
  }) async {
    hasCompletedOnboarding = true;
    onboardingHeardFrom = heardFrom;
    onboardingBirthDob = birthDob;
    onboardingExams = exams;
    onboardingFrequency = studyFrequency;
    onboardingSingleGo = singleGoDuration;
    onboardingDistractions = distractions;
    onboardingPhoneUsage = phoneUsage;
    onboardingBestStudyTime = bestStudyTime;
    dailyGoalHours = dailyStudyHours;
    studyPlan = plan;
    if (signedInAccount != null) {
      account = signedInAccount;
    }
    _configureDefaultPomodoro(blockCount: 1);
    await _saveToDisk();
    _safeNotify();
  }

  Future<void> saveAccount(UserAccount updated) async {
    account = updated;
    if (updated.dob.isNotEmpty) onboardingBirthDob = updated.dob;
    await _saveToDisk();
    _safeNotify();
  }

  Future<void> updateParentEmail(String parentEmail) async {
    account = account.copyWith(parentEmail: parentEmail.trim());
    await AuthService.registerLocalAccount(account: account);
    await _saveToDisk();
    _safeNotify();
  }

  Future<void> signOut() async {
    account = account.copyWith(isSignedIn: false);
    await _saveToDisk();
    _safeNotify();
  }

  Future<void> refreshPermissionsAndScreenTime() async {
    hasUsagePermission = await NativeBridge.hasUsagePermission();
    hasOverlayPermission = await NativeBridge.hasOverlayPermission();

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
      for (final d in days) {
        if (d.dateKey.isNotEmpty) {
          _dailyTotalScreenMs[d.dateKey] = d.totalMs;
          _dailyDistractingMs[d.dateKey] = d.distractingMs;
        }
      }
      isScreenTimeLoading = false;
    }
    _safeNotify();
  }

  Future<void> requestUsageAccess() async {
    await NativeBridge.openUsageSettings();
  }

  Future<void> requestOverlayAccess() async {
    await NativeBridge.openOverlaySettings();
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

  Future<void> toggleBlockedPackage(String pkg) async {
    if (selectedBlockedPackages.contains(pkg)) {
      selectedBlockedPackages.remove(pkg);
    } else {
      selectedBlockedPackages.add(pkg);
    }
    _safeNotify();
    await _saveToDisk();
    await _pushBlockerConfig(enabled: _shouldBlockNow);
    await refreshPermissionsAndScreenTime();
  }

  /// Syncs exact elapsed time when returning from background / closed app
  Future<void> reconcileBackgroundTimer() async {
    if (!isTimerRunning || activeSegmentEndEpochMs <= 0) return;
    if (_handlingSegmentTransition) return;
    _handlingSegmentTransition = true;

    try {
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final today = _todayKey();

      while (isTimerRunning && activeSegmentEndEpochMs > 0) {
        final remMs = activeSegmentEndEpochMs - nowMs;
        if (remMs > 0) {
          final newRemSec = (remMs / 1000).ceil();
          final prevRemSec = segmentRemainingSeconds;
          final progressed = math.max(0, prevRemSec - newRemSec);
          if (!currentSegment.isBreak && progressed > 0) {
            totalStudySeconds += progressed;
            _dailyFocusSeconds[today] =
                (_dailyFocusSeconds[today] ?? 0) + progressed;
          }
          segmentRemainingSeconds = newRemSec;
          break;
        } else {
          // Segment completed while app was closed
          final seg = currentSegment;
          if (!seg.isBreak) {
            final leftover = math.max(0, segmentRemainingSeconds);
            totalStudySeconds += leftover;
            _dailyFocusSeconds[today] =
                (_dailyFocusSeconds[today] ?? 0) + leftover;
            _dailySessions[today] = (_dailySessions[today] ?? 0) + 1;
            completedStudyBlocksTotal++;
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
          }

          if (currentSegmentIndex + 1 < activeSegments.length) {
            final finishedEnd = activeSegmentEndEpochMs;
            currentSegmentIndex++;
            segmentRemainingSeconds = currentSegment.totalSeconds;
            activeSegmentStartEpochMs = finishedEnd;
            activeSegmentEndEpochMs =
                finishedEnd + currentSegment.totalSeconds * 1000;
          } else {
            _stopRunningInternals();
            _configureDefaultPomodoro(blockCount: 1);
            break;
          }
        }
      }

      if (isTimerRunning) {
        _startTickerLoop();
        _syncNativeTimerAndOverlay();
      }
      await _saveToDisk();
      _safeNotify();
    } finally {
      _handlingSegmentTransition = false;
    }
  }

  Future<void> _loadFromDisk() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      isDarkMode = prefs.getBool('isDarkMode') ?? true;
      hasCompletedOnboarding = prefs.getBool('hasCompletedOnboarding') ?? false;
      onboardingHeardFrom = prefs.getString('onboardingHeardFrom') ?? '';
      onboardingBirthDob = prefs.getString('onboardingBirthDob') ?? '';
      onboardingExams = prefs.getStringList('onboardingExams') ?? [];
      onboardingFrequency = prefs.getString('onboardingFrequency') ?? '';
      onboardingSingleGo = prefs.getString('onboardingSingleGo') ?? '';
      onboardingDistractions =
          prefs.getStringList('onboardingDistractions') ?? [];
      onboardingPhoneUsage = prefs.getString('onboardingPhoneUsage') ?? '';
      onboardingBestStudyTime =
          prefs.getString('onboardingBestStudyTime') ?? '';
      dailyGoalHours = prefs.getInt('dailyGoalHours') ?? 2;
      final planIdx = prefs.getInt('studyPlanIndex') ?? 2;
      studyPlan = StudyPlanType
          .values[planIdx.clamp(0, StudyPlanType.values.length - 1)];
      completedStudyBlocksTotal =
          prefs.getInt('completedStudyBlocksTotal') ?? 0;
      totalStudySeconds = prefs.getInt('totalStudySeconds') ?? 0;

      final acctJson = prefs.getString('userAccount');
      if (acctJson != null) {
        account = UserAccount.fromMap(
          Map<String, dynamic>.from(jsonDecode(acctJson) as Map),
        );
      }

      final blocked = prefs.getStringList('selectedBlockedPackages');
      if (blocked != null) selectedBlockedPackages = blocked;

      final settingsJson = prefs.getString('dashboardSettings');
      if (settingsJson != null) {
        final s = jsonDecode(settingsJson) as Map<String, dynamic>;
        settings = DashboardSettings(
          showStatsBanner: s['showStatsBanner'] as bool? ?? true,
          showWeeklyOverview: s['showWeeklyOverview'] as bool? ?? true,
          showExtraInfo: s['showExtraInfo'] as bool? ?? true,
          showAdSpace: s['showAdSpace'] as bool? ?? true,
          enableSystemOverlay: s['enableSystemOverlay'] as bool? ?? true,
        );
      }

      final focusJson = prefs.getString('dailyFocusSeconds');
      if (focusJson != null) {
        final d = jsonDecode(focusJson) as Map<String, dynamic>;
        _dailyFocusSeconds
          ..clear()
          ..addAll(d.map((k, v) => MapEntry(k, (v as num).toInt())));
      }
      final sessionsJson = prefs.getString('dailySessions');
      if (sessionsJson != null) {
        final d = jsonDecode(sessionsJson) as Map<String, dynamic>;
        _dailySessions
          ..clear()
          ..addAll(d.map((k, v) => MapEntry(k, (v as num).toInt())));
      }
      final cleanJson = prefs.getString('dailyCleanFocus');
      if (cleanJson != null) {
        final d = jsonDecode(cleanJson) as Map<String, dynamic>;
        _dailyCleanFocus
          ..clear()
          ..addAll(d.map((k, v) => MapEntry(k, v as bool)));
      }
      final tasksJson = prefs.getString('studyTasks');
      if (tasksJson != null) {
        final d = jsonDecode(tasksJson) as List<dynamic>;
        tasks
          ..clear()
          ..addAll(d.map((e) {
            final m = e as Map<String, dynamic>;
            return StudyTask(
              id: m['id'] as String,
              title: m['title'] as String,
              isCompleted: m['isCompleted'] as bool? ?? false,
            );
          }));
      }
      final lecJson = prefs.getString('savedLectures');
      if (lecJson != null) {
        final d = jsonDecode(lecJson) as List<dynamic>;
        lectures
          ..clear()
          ..addAll(d.map((e) {
            final m = e as Map<String, dynamic>;
            return SavedLecture(
              id: m['id'] as String,
              link: m['link'] as String? ?? '',
              title: m['title'] as String? ?? 'Study Video',
              subject: m['subject'] as String? ?? '',
            );
          }));
      }

      final segsJson = prefs.getString('activeSegments');
      if (segsJson != null) {
        final d = jsonDecode(segsJson) as List<dynamic>;
        activeSegments = d
            .map((e) =>
                PomodoroSegment.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
      if (activeSegments.isEmpty) {
        _configureDefaultPomodoro(blockCount: 1);
      } else {
        currentSegmentIndex = (prefs.getInt('currentSegmentIndex') ?? 0)
            .clamp(0, activeSegments.length - 1);
        segmentRemainingSeconds = prefs.getInt('segmentRemainingSeconds') ??
            currentSegment.totalSeconds;
      }
      isTimerRunning = prefs.getBool('isTimerRunning') ?? false;
      activeSegmentStartEpochMs =
          prefs.getInt('activeSegmentStartEpochMs') ?? 0;
      activeSegmentEndEpochMs = prefs.getInt('activeSegmentEndEpochMs') ?? 0;
      final startMs = prefs.getInt('sessionStartEpochMs') ?? 0;
      sessionStartTime =
          startMs > 0 ? DateTime.fromMillisecondsSinceEpoch(startMs) : null;

      if (isTimerRunning) {
        await reconcileBackgroundTimer();
      }
      await refreshPermissionsAndScreenTime();
      _safeNotify();
    } catch (_) {
      _configureDefaultPomodoro(blockCount: 1);
    } finally {
      if (!_initCompleter.isCompleted) _initCompleter.complete();
    }
  }

  Future<void> _saveToDisk() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isDarkMode', isDarkMode);
      await prefs.setBool('hasCompletedOnboarding', hasCompletedOnboarding);
      await prefs.setString('userAccount', jsonEncode(account.toMap()));
      await prefs.setString('onboardingHeardFrom', onboardingHeardFrom);
      await prefs.setString('onboardingBirthDob', onboardingBirthDob);
      await prefs.setStringList('onboardingExams', onboardingExams);
      await prefs.setString('onboardingFrequency', onboardingFrequency);
      await prefs.setString('onboardingSingleGo', onboardingSingleGo);
      await prefs.setStringList(
          'onboardingDistractions', onboardingDistractions);
      await prefs.setString('onboardingPhoneUsage', onboardingPhoneUsage);
      await prefs.setString('onboardingBestStudyTime', onboardingBestStudyTime);
      await prefs.setInt('dailyGoalHours', dailyGoalHours);
      await prefs.setInt('studyPlanIndex', studyPlan.index);
      await prefs.setInt(
          'completedStudyBlocksTotal', completedStudyBlocksTotal);
      await prefs.setInt('totalStudySeconds', totalStudySeconds);
      await prefs.setStringList(
          'selectedBlockedPackages', selectedBlockedPackages);
      await prefs.setString(
        'dashboardSettings',
        jsonEncode({
          'showStatsBanner': settings.showStatsBanner,
          'showWeeklyOverview': settings.showWeeklyOverview,
          'showExtraInfo': settings.showExtraInfo,
          'showAdSpace': settings.showAdSpace,
          'enableSystemOverlay': settings.enableSystemOverlay,
        }),
      );
      await prefs.setString(
          'dailyFocusSeconds', jsonEncode(_dailyFocusSeconds));
      await prefs.setString('dailySessions', jsonEncode(_dailySessions));
      await prefs.setString('dailyCleanFocus', jsonEncode(_dailyCleanFocus));
      await prefs.setString(
        'studyTasks',
        jsonEncode(tasks
            .map((t) =>
                {'id': t.id, 'title': t.title, 'isCompleted': t.isCompleted})
            .toList()),
      );
      await prefs.setString(
        'savedLectures',
        jsonEncode(lectures
            .map((l) => {
                  'id': l.id,
                  'link': l.link,
                  'title': l.title,
                  'subject': l.subject,
                })
            .toList()),
      );
      await prefs.setString(
        'activeSegments',
        jsonEncode(activeSegments.map((s) => s.toMap()).toList()),
      );
      await prefs.setInt('currentSegmentIndex', currentSegmentIndex);
      await prefs.setInt('segmentRemainingSeconds', segmentRemainingSeconds);
      await prefs.setBool('isTimerRunning', isTimerRunning);
      await prefs.setInt(
          'activeSegmentStartEpochMs', activeSegmentStartEpochMs);
      await prefs.setInt('activeSegmentEndEpochMs', activeSegmentEndEpochMs);
      await prefs.setInt(
        'sessionStartEpochMs',
        sessionStartTime?.millisecondsSinceEpoch ?? 0,
      );
    } catch (_) {}
  }

  void _syncNativeTimerAndOverlay() {
    unawaited(_pushBlockerConfig(enabled: _shouldBlockNow));

    if (!isTimerRunning || activeSegmentEndEpochMs <= 0) {
      NativeBridge.stopTimerService();
      NativeBridge.hideOverlay();
      return;
    }
    NativeBridge.startTimerService(
      endEpochMs: activeSegmentEndEpochMs,
      label: currentPhaseLabel,
      isBreak: currentSegment.isBreak,
    );
    if (settings.enableSystemOverlay && hasOverlayPermission) {
      NativeBridge.showOverlay(
        endEpochMs: activeSegmentEndEpochMs,
        isBreak: currentSegment.isBreak,
      );
    }
  }

  void _stopRunningInternals() {
    _ticker?.cancel();
    isTimerRunning = false;
    activeSegmentStartEpochMs = 0;
    activeSegmentEndEpochMs = 0;
    _handlingSegmentTransition = false;
    unawaited(_pushBlockerConfig(enabled: false));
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
      }
      segmentRemainingSeconds = newRemSec;

      if (remMs <= 0) {
        _handlingSegmentTransition = true;
        try {
          if (!currentSegment.isBreak) {
            _dailySessions[today] = (_dailySessions[today] ?? 0) + 1;
            completedStudyBlocksTotal++;
            final violated = activeSegmentStartEpochMs > 0
                ? await NativeBridge.wasBlockedAppOpened(
                    startMs: activeSegmentStartEpochMs,
                    endMs: nowMs,
                    blockedPackages: selectedBlockedPackages,
                  )
                : false;
            if (_dailyCleanFocus[today] == null) {
              _dailyCleanFocus[today] = !violated;
            } else if (violated) {
              _dailyCleanFocus[today] = false;
            }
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
            _configureDefaultPomodoro(blockCount: 1);
            await _saveToDisk();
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
        _saveToDisk();
      }
      _safeNotify();
    });
  }

  Future<void> toggleTimerRunning() async {
    if (isTimerRunning) {
      _stopRunningInternals();
      await _saveToDisk();
      _safeNotify();
      return;
    }

    await NativeBridge.requestNotificationPermission();

    if (overlayMode == TimerOverlayMode.hidden ||
        overlayMode == TimerOverlayMode.pill) {
      overlayMode = TimerOverlayMode.card;
    }
    if (segmentRemainingSeconds <= 0) {
      _configureDefaultPomodoro(blockCount: 1);
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    sessionStartTime ??= DateTime.now();
    activeSegmentStartEpochMs = nowMs;
    activeSegmentEndEpochMs = nowMs + (segmentRemainingSeconds * 1000);
    isTimerRunning = true;

    _syncNativeTimerAndOverlay();
    _startTickerLoop();
    await _saveToDisk();
    _safeNotify();
  }

  void startQuickSprint(int minutes) {
    _stopRunningInternals();
    final mins = minutes < 5 ? 5 : minutes;
    activeSegments = [PomodoroSegment(isBreak: false, minutes: mins)];
    currentSegmentIndex = 0;
    segmentRemainingSeconds = mins * 60;
    sessionStartTime = DateTime.now();
    overlayMode = TimerOverlayMode.card;
    currentDestination = AppDestination.dashboard;
    unawaited(toggleTimerRunning());
  }

  void addTwoMinutes() {
    segmentRemainingSeconds += 120;
    if (isTimerRunning && activeSegmentEndEpochMs > 0) {
      activeSegmentEndEpochMs += 120000;
      _syncNativeTimerAndOverlay();
    }
    _saveToDisk();
    _safeNotify();
  }

  void completeEmergencyStop() {
    _stopRunningInternals();
    _configureDefaultPomodoro(blockCount: 1);
    overlayMode = TimerOverlayMode.pill;
    _saveToDisk();
    _safeNotify();
  }

  Future<void> resetAllProgress() async {
    _stopRunningInternals();
    completedStudyBlocksTotal = 0;
    totalStudySeconds = 0;
    _dailyFocusSeconds.clear();
    _dailySessions.clear();
    _dailyCleanFocus.clear();
    tasks.clear();
    lectures.clear();
    _configureDefaultPomodoro(blockCount: 1);
    await _saveToDisk();
    _safeNotify();
  }

  void toggleTheme() {
    isDarkMode = !isDarkMode;
    _saveToDisk();
    _safeNotify();
  }

  void setDestination(AppDestination dest) {
    currentDestination = dest;
    _safeNotify();
  }

  void selectDay(int index) {
    selectedDayIndex = index;
    _safeNotify();
  }

  void toggleExtraInfo() {
    settings = settings.copyWith(showExtraInfo: !settings.showExtraInfo);
    _saveToDisk();
    _safeNotify();
  }

  void updateSettings(DashboardSettings updated) {
    settings = updated;
    if (!updated.enableSystemOverlay) {
      NativeBridge.hideOverlay();
    } else if (isTimerRunning && hasOverlayPermission) {
      NativeBridge.showOverlay(
        endEpochMs: activeSegmentEndEpochMs,
        isBreak: currentSegment.isBreak,
      );
    }
    _saveToDisk();
    _safeNotify();
  }

  void setOverlayMode(TimerOverlayMode mode) {
    overlayMode = mode;
    _safeNotify();
  }

  void toggleFocusMusic() {
    isFocusMusicPlaying = !isFocusMusicPlaying;
    _safeNotify();
  }

  void selectFocusMusic(String track) {
    selectedFocusMusic = track;
    isFocusMusicPlaying = track != 'Silent Mode';
    _safeNotify();
  }

  void toggleTask(String id) {
    final idx = tasks.indexWhere((t) => t.id == id);
    if (idx != -1) {
      tasks[idx].isCompleted = !tasks[idx].isCompleted;
      _saveToDisk();
      _safeNotify();
    }
  }

  void addTask(String title) {
    if (title.trim().isEmpty) return;
    tasks.add(StudyTask(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title.trim(),
    ));
    _saveToDisk();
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
      _saveToDisk();
      _safeNotify();
    }
  }

  void deleteTask(String id) {
    tasks.removeWhere((t) => t.id == id);
    _saveToDisk();
    _safeNotify();
  }

  void addLecture({
    required String link,
    String title = '',
    String subject = '',
  }) {
    final cleanLink = link.trim();
    if (cleanLink.isEmpty) return;
    lectures.add(SavedLecture(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      link: cleanLink,
      title: title.trim().isNotEmpty ? title.trim() : cleanLink,
      subject: subject.trim(),
    ));
    _saveToDisk();
    _safeNotify();
  }

  void deleteLecture(String id) {
    lectures.removeWhere((l) => l.id == id);
    _saveToDisk();
    _safeNotify();
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker?.cancel();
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
