import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/models/study_models.dart';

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
}

class PomodoroPresetOption {
  final int blockCount;
  final int totalMinutes;
  final String formulaLabel; // e.g., "40+10+40"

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

  Future<void> get initializedFuture => _initCompleter.future;

  AppState() {
    Future<void>.microtask(_loadFromDisk);
  }

  bool isDarkMode = true;
  AppDestination currentDestination = AppDestination.dashboard;

  // One-time onboarding state & answers
  bool hasCompletedOnboarding = false;
  String onboardingHeardFrom = '';
  String onboardingBirthYear = '';
  List<String> onboardingExams = [];
  String onboardingFrequency = '';
  String onboardingSingleGo = '';
  List<String> onboardingDistractions = [];
  String onboardingPhoneUsage = '';
  String onboardingBestStudyTime = '';
  int dailyGoalHours = 2;
  StudyPlanType studyPlan = StudyPlanType.focusAchiever;

  // Progression: every 3 completed study blocks grows block length by +5 min (cap 60m)
  int completedStudyBlocksTotal = 0;

  // Starts at 0 for a first-time user
  int totalStudySeconds = 0;
  int selectedDayIndex = 6; // Today
  DashboardSettings settings = const DashboardSettings();

  // Real daily logs keyed by 'YYYY-MM-DD'
  final Map<String, int> _dailyFocusSeconds = {};
  final Map<String, int> _dailySessions = {};

  // Pomodoro Engine State (replaces raw open timer)
  TimerOverlayMode overlayMode = TimerOverlayMode.pill;
  bool isTimerRunning = false;
  List<PomodoroSegment> activeSegments = const [
    PomodoroSegment(isBreak: false, minutes: 40),
  ];
  int currentSegmentIndex = 0;
  int segmentRemainingSeconds = 40 * 60;
  DateTime? sessionStartTime;
  DateTime? _lastTickTime;
  int _unsavedTicks = 0;
  Timer? _ticker;

  // Focus Music
  String selectedFocusMusic = AppConstants.focusMusicTracks.first;
  bool isFocusMusicPlaying = false;

  // Empty by default — written only by the student
  final List<StudyTask> tasks = [];
  final List<SavedLecture> lectures = [];

  // Activates once community backend / more users join
  final bool isLeaderboardActive = false;

  static const _dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  String _dateKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _todayKey() => _dateKey(DateTime.now());

  /// Current study block duration grows by +5m every 3 successfully completed blocks
  int get currentStudyBlockMinutes {
    final bonusSteps = completedStudyBlocksTotal ~/ 3;
    return (studyPlan.baseStudyMinutes + bonusSteps * 5).clamp(15, 60);
  }

  int get currentBreakBlockMinutes {
    return currentStudyBlockMinutes >= 35 ? 10 : studyPlan.baseBreakMinutes;
  }

  /// Dynamic presets: S, S+B+S, S+B+S+B+S (e.g., 40, 90, 140 for Focus Achiever)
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

  int get totalSessionPlannedSeconds {
    int sum = 0;
    for (final seg in activeSegments) {
      sum += seg.totalSeconds;
    }
    return sum;
  }

  int get totalSessionRemainingSeconds {
    int sum = segmentRemainingSeconds;
    for (int i = currentSegmentIndex + 1; i < activeSegments.length; i++) {
      sum += activeSegments[i].totalSeconds;
    }
    return sum;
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
      return 'Break (${currentSegment.minutes}m)';
    }
    return totalStudies > 1
        ? 'Study $studyIndex/$totalStudies'
        : (isTimerRunning ? 'Focusing' : studyPlan.displayName);
  }

  int get totalStudyMinutes => totalStudySeconds ~/ 60;

  double get totalStudyHours => totalStudySeconds / 3600.0;

  bool get hasAnyFocusData => totalStudySeconds > 0;

  int get totalCompletedSessions {
    int sum = 0;
    for (final v in _dailySessions.values) {
      sum += v;
    }
    return sum;
  }

  SwordMilestone get nextMilestone {
    for (final m in AppConstants.swordMilestones) {
      if (totalStudyHours < m.targetHours) return m;
    }
    return AppConstants.swordMilestones.last;
  }

  double get milestoneProgress {
    final target = nextMilestone.targetHours.toDouble();
    if (target <= 0) return 0.0;
    return (totalStudyHours / target).clamp(0.0, 1.0);
  }

  double get hoursRemainingForMilestone {
    return (nextMilestone.targetHours - totalStudyHours).clamp(0.0, 9999.0);
  }

  List<DayStudyStats> get weeklyStats {
    final now = DateTime.now();
    return List.generate(7, (i) {
      final date = now.subtract(Duration(days: 6 - i));
      final key = _dateKey(date);
      final secs = _dailyFocusSeconds[key] ?? 0;
      final sessions = _dailySessions[key] ?? 0;
      return DayStudyStats(
        dayLetter: _dayLetters[date.weekday - 1],
        dayNumber: date.day,
        focusHours: secs / 3600.0,
        screenHours: 0.0,
        completedSessions: sessions,
        topPercentile: 0,
      );
    });
  }

  List<PerformancePoint> get performanceData {
    final now = DateTime.now();
    return List.generate(20, (i) {
      final date = now.subtract(Duration(days: 19 - i));
      final key = _dateKey(date);
      final secs = _dailyFocusSeconds[key] ?? 0;
      return PerformancePoint(
        label: '${date.day}',
        focusHours: secs / 3600.0,
        screenHours: 0.0,
      );
    });
  }

  DayStudyStats get selectedDay {
    final list = weeklyStats;
    final idx = selectedDayIndex.clamp(0, list.length - 1);
    return list[idx];
  }

  int get selectedDayFocusSeconds {
    final now = DateTime.now();
    final date = now.subtract(Duration(days: 6 - selectedDayIndex.clamp(0, 6)));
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
    if (h == 0) return '${m}m ${s}s';
    return '${h}h ${m}m';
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
  }

  void selectPomodoroBlockCount(int count) {
    _ticker?.cancel();
    isTimerRunning = false;
    _lastTickTime = null;
    _configureDefaultPomodoro(blockCount: count.clamp(1, 3));
    notifyListeners();
  }

  /// Allows any custom single session between 15 min and currentStudyBlockMinutes
  void selectCustomShortPomodoro(int minutes) {
    _ticker?.cancel();
    isTimerRunning = false;
    _lastTickTime = null;
    final clamped = minutes.clamp(15, currentStudyBlockMinutes);
    activeSegments = [PomodoroSegment(isBreak: false, minutes: clamped)];
    currentSegmentIndex = 0;
    segmentRemainingSeconds = clamped * 60;
    sessionStartTime = null;
    notifyListeners();
  }

  void setStudyPlan(StudyPlanType plan) {
    studyPlan = plan;
    if (!isTimerRunning) {
      _configureDefaultPomodoro(blockCount: 1);
    }
    _saveToDisk();
    notifyListeners();
  }

  Future<void> completeOnboarding({
    required String heardFrom,
    required String birthYear,
    required List<String> exams,
    required String studyFrequency,
    required String singleGoDuration,
    required List<String> distractions,
    required String phoneUsage,
    required String bestStudyTime,
    required int dailyStudyHours,
    required StudyPlanType plan,
  }) async {
    hasCompletedOnboarding = true;
    onboardingHeardFrom = heardFrom;
    onboardingBirthYear = birthYear;
    onboardingExams = exams;
    onboardingFrequency = studyFrequency;
    onboardingSingleGo = singleGoDuration;
    onboardingDistractions = distractions;
    onboardingPhoneUsage = phoneUsage;
    onboardingBestStudyTime = bestStudyTime;
    dailyGoalHours = dailyStudyHours;
    studyPlan = plan;
    _configureDefaultPomodoro(blockCount: 1);
    await _saveToDisk();
    notifyListeners();
  }

  Future<void> _loadFromDisk() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      isDarkMode = prefs.getBool('isDarkMode') ?? true;
      hasCompletedOnboarding = prefs.getBool('hasCompletedOnboarding') ?? false;
      onboardingHeardFrom = prefs.getString('onboardingHeardFrom') ?? '';
      onboardingBirthYear = prefs.getString('onboardingBirthYear') ?? '';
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
      studyPlan =
          StudyPlanType.values[planIdx.clamp(0, StudyPlanType.values.length - 1)];
      completedStudyBlocksTotal =
          prefs.getInt('completedStudyBlocksTotal') ?? 0;
      totalStudySeconds = prefs.getInt('totalStudySeconds') ?? 0;

      final focusJson = prefs.getString('dailyFocusSeconds');
      if (focusJson != null) {
        final decoded = jsonDecode(focusJson) as Map<String, dynamic>;
        _dailyFocusSeconds
          ..clear()
          ..addAll(decoded.map((k, v) => MapEntry(k, (v as num).toInt())));
      }

      final sessionsJson = prefs.getString('dailySessions');
      if (sessionsJson != null) {
        final decoded = jsonDecode(sessionsJson) as Map<String, dynamic>;
        _dailySessions
          ..clear()
          ..addAll(decoded.map((k, v) => MapEntry(k, (v as num).toInt())));
      }

      final tasksJson = prefs.getString('studyTasks');
      if (tasksJson != null) {
        final decoded = jsonDecode(tasksJson) as List<dynamic>;
        tasks
          ..clear()
          ..addAll(decoded.map((item) {
            final map = item as Map<String, dynamic>;
            return StudyTask(
              id: map['id'] as String,
              title: map['title'] as String,
              isCompleted: map['isCompleted'] as bool? ?? false,
            );
          }));
      }

      final lecturesJson = prefs.getString('savedLectures');
      if (lecturesJson != null) {
        final decoded = jsonDecode(lecturesJson) as List<dynamic>;
        lectures
          ..clear()
          ..addAll(decoded.map((item) {
            final map = item as Map<String, dynamic>;
            return SavedLecture(
              id: map['id'] as String,
              link: map['link'] as String? ?? map['note'] as String? ?? '',
              title: map['title'] as String? ?? 'Study Video',
              subject: map['subject'] as String? ?? '',
            );
          }));
      }

      _configureDefaultPomodoro(blockCount: 1);
      notifyListeners();
    } catch (_) {
      _configureDefaultPomodoro(blockCount: 1);
    } finally {
      if (!_initCompleter.isCompleted) {
        _initCompleter.complete();
      }
    }
  }

  Future<void> _saveToDisk() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isDarkMode', isDarkMode);
      await prefs.setBool('hasCompletedOnboarding', hasCompletedOnboarding);
      await prefs.setString('onboardingHeardFrom', onboardingHeardFrom);
      await prefs.setString('onboardingBirthYear', onboardingBirthYear);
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
      await prefs.setString('dailyFocusSeconds', jsonEncode(_dailyFocusSeconds));
      await prefs.setString('dailySessions', jsonEncode(_dailySessions));
      await prefs.setString(
        'studyTasks',
        jsonEncode(
          tasks
              .map((t) => {
                    'id': t.id,
                    'title': t.title,
                    'isCompleted': t.isCompleted,
                  })
              .toList(),
        ),
      );
      await prefs.setString(
        'savedLectures',
        jsonEncode(
          lectures
              .map((l) => {
                    'id': l.id,
                    'link': l.link,
                    'title': l.title,
                    'subject': l.subject,
                  })
              .toList(),
        ),
      );
    } catch (_) {
      // Ignore storage errors silently
    }
  }

  Future<void> resetAllProgress() async {
    _ticker?.cancel();
    isTimerRunning = false;
    _lastTickTime = null;
    completedStudyBlocksTotal = 0;
    totalStudySeconds = 0;
    _dailyFocusSeconds.clear();
    _dailySessions.clear();
    tasks.clear();
    lectures.clear();
    _configureDefaultPomodoro(blockCount: 1);
    await _saveToDisk();
    notifyListeners();
  }

  void toggleTheme() {
    isDarkMode = !isDarkMode;
    _saveToDisk();
    notifyListeners();
  }

  void setDestination(AppDestination dest) {
    currentDestination = dest;
    notifyListeners();
  }

  void selectDay(int index) {
    selectedDayIndex = index;
    notifyListeners();
  }

  void toggleExtraInfo() {
    settings = settings.copyWith(showExtraInfo: !settings.showExtraInfo);
    notifyListeners();
  }

  void updateSettings(DashboardSettings updated) {
    settings = updated;
    notifyListeners();
  }

  void setOverlayMode(TimerOverlayMode mode) {
    overlayMode = mode;
    notifyListeners();
  }

  void startQuickSprint(int minutes) {
    _ticker?.cancel();
    isTimerRunning = false;
    _lastTickTime = null;
    final mins = minutes < 5 ? 5 : minutes;
    activeSegments = [PomodoroSegment(isBreak: false, minutes: mins)];
    currentSegmentIndex = 0;
    segmentRemainingSeconds = mins * 60;
    sessionStartTime = DateTime.now();
    overlayMode = TimerOverlayMode.card;
    currentDestination = AppDestination.dashboard;
    toggleTimerRunning();
  }

  void toggleTimerRunning() {
    if (isTimerRunning) {
      _ticker?.cancel();
      isTimerRunning = false;
      _lastTickTime = null;
      _saveToDisk();
      notifyListeners();
      return;
    }

    // Clicking Play always opens the sleek half-screen popup
    if (overlayMode == TimerOverlayMode.hidden ||
        overlayMode == TimerOverlayMode.pill) {
      overlayMode = TimerOverlayMode.card;
    }

    if (segmentRemainingSeconds <= 0) {
      _configureDefaultPomodoro(blockCount: 1);
    }

    sessionStartTime ??= DateTime.now();
    isTimerRunning = true;
    _lastTickTime = DateTime.now();
    _ticker?.cancel();

    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      final now = DateTime.now();
      final delta = _lastTickTime == null
          ? 1
          : now.difference(_lastTickTime!).inSeconds;
      if (delta <= 0) return;
      _lastTickTime = now;

      int remainingDelta = delta;
      final today = _todayKey();

      while (remainingDelta > 0 && isTimerRunning) {
        final seg = currentSegment;
        final step = remainingDelta > segmentRemainingSeconds
            ? segmentRemainingSeconds
            : remainingDelta;

        segmentRemainingSeconds -= step;
        remainingDelta -= step;

        if (!seg.isBreak) {
          totalStudySeconds += step;
          _dailyFocusSeconds[today] = (_dailyFocusSeconds[today] ?? 0) + step;
        }

        if (segmentRemainingSeconds <= 0) {
          if (!seg.isBreak) {
            _dailySessions[today] = (_dailySessions[today] ?? 0) + 1;
            completedStudyBlocksTotal++;
          }

          if (currentSegmentIndex + 1 < activeSegments.length) {
            currentSegmentIndex++;
            segmentRemainingSeconds = currentSegment.totalSeconds;
          } else {
            // Finished entire Pomodoro sequence
            _ticker?.cancel();
            isTimerRunning = false;
            _lastTickTime = null;
            _configureDefaultPomodoro(blockCount: 1);
            _saveToDisk();
            break;
          }
        }
      }

      _unsavedTicks += delta;
      if (_unsavedTicks >= 5) {
        _unsavedTicks = 0;
        _saveToDisk();
      }
      notifyListeners();
    });

    notifyListeners();
  }

  void addTwoMinutes() {
    segmentRemainingSeconds += 120;
    notifyListeners();
  }

  void toggleFocusMusic() {
    isFocusMusicPlaying = !isFocusMusicPlaying;
    notifyListeners();
  }

  void selectFocusMusic(String track) {
    selectedFocusMusic = track;
    isFocusMusicPlaying = track != 'Silent Mode';
    notifyListeners();
  }

  void toggleTask(String id) {
    final idx = tasks.indexWhere((t) => t.id == id);
    if (idx != -1) {
      tasks[idx].isCompleted = !tasks[idx].isCompleted;
      _saveToDisk();
      notifyListeners();
    }
  }

  void addTask(String title) {
    if (title.trim().isEmpty) return;
    tasks.add(
      StudyTask(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: title.trim(),
      ),
    );
    _saveToDisk();
    notifyListeners();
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
      notifyListeners();
    }
  }

  void deleteTask(String id) {
    tasks.removeWhere((t) => t.id == id);
    _saveToDisk();
    notifyListeners();
  }

  void addLecture({
    required String link,
    String title = '',
    String subject = '',
  }) {
    final cleanLink = link.trim();
    if (cleanLink.isEmpty) return;
    final derivedTitle = title.trim().isNotEmpty ? title.trim() : cleanLink;
    lectures.add(
      SavedLecture(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        link: cleanLink,
        title: derivedTitle,
        subject: subject.trim(),
      ),
    );
    _saveToDisk();
    notifyListeners();
  }

  void deleteLecture(String id) {
    lectures.removeWhere((l) => l.id == id);
    _saveToDisk();
    notifyListeners();
  }

  void completeEmergencyStop() {
    _ticker?.cancel();
    isTimerRunning = false;
    _lastTickTime = null;
    _configureDefaultPomodoro(blockCount: 1);
    overlayMode = TimerOverlayMode.pill;
    _saveToDisk();
    notifyListeners();
  }

  @override
  void dispose() {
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
    assert(scope != null, 'AppStateScope not found in widget tree');
    return scope!.notifier!;
  }
}
