import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/models/study_models.dart';

enum AppDestination { dashboard, idnfls, youtube, leaderboard, settings }

enum TimerOverlayMode { hidden, pill, card, fullscreen }

class SavedLecture {
  final String id;
  final String title;
  final String subject;
  final String note;

  const SavedLecture({
    required this.id,
    required this.title,
    required this.subject,
    required this.note,
  });
}

class AppState extends ChangeNotifier {
  AppState() {
    Future<void>.microtask(_loadFromDisk);
  }

  bool isDarkMode = true;
  AppDestination currentDestination = AppDestination.dashboard;

  // Starts at 0 for every first-time user
  int totalStudySeconds = 0;
  int selectedDayIndex = 6; // Today
  DashboardSettings settings = const DashboardSettings();

  // No preset target — filled in by the student
  String customTargetName = '';
  double customTargetHours = 0;

  // Real daily logs keyed by 'YYYY-MM-DD'
  final Map<String, int> _dailyFocusSeconds = {};
  final Map<String, int> _dailySessions = {};

  // Timer starts at 00:00:00
  TimerOverlayMode overlayMode = TimerOverlayMode.pill;
  bool isTimerRunning = false;
  bool isCountdownMode = false;
  int totalPeriodSeconds = 0;
  int remainingSeconds = 0;
  int elapsedStopwatchSeconds = 0;
  bool _sessionCountedForCurrentRun = false;
  DateTime? _lastTickTime;
  int _unsavedTicks = 0;
  Timer? _ticker;

  // Focus Music
  String selectedFocusMusic = AppConstants.focusMusicTracks.first;
  bool isFocusMusicPlaying = false;

  // Empty by default — written only by the student
  final List<StudyTask> tasks = [];
  final List<SavedLecture> lectures = [];

  // Leaderboard activates only once community backend / enough users join
  final bool isLeaderboardActive = false;

  static const _dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  String _dateKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _todayKey() => _dateKey(DateTime.now());

  int get totalStudyMinutes => totalStudySeconds ~/ 60;

  double get totalStudyHours => totalStudySeconds / 3600.0;

  bool get hasCustomTarget => customTargetHours > 0;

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
    if (!hasCustomTarget || customTargetHours <= 0) return 0.0;
    return (totalStudyHours / customTargetHours).clamp(0.0, 1.0);
  }

  double get hoursRemainingForTarget {
    if (!hasCustomTarget) return 0.0;
    return (customTargetHours - totalStudyHours).clamp(0.0, 9999.0);
  }

  /// Real last 7 calendar days ending today — all start at 0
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

  /// Real last 20 calendar days ending today — all start at 0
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

  double get timerProgress {
    if (isCountdownMode && totalPeriodSeconds > 0) {
      return (remainingSeconds / totalPeriodSeconds).clamp(0.0, 1.0);
    }
    if (elapsedStopwatchSeconds <= 0) return 0.0;
    final frac = (elapsedStopwatchSeconds % 3600) / 3600.0;
    return frac < 0.02 ? 0.02 : frac;
  }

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
    final displaySeconds =
        isCountdownMode ? remainingSeconds : elapsedStopwatchSeconds;
    final hrs = (displaySeconds ~/ 3600).toString().padLeft(2, '0');
    final mins = ((displaySeconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final secs = (displaySeconds % 60).toString().padLeft(2, '0');
    return '$hrs:$mins:$secs';
  }

  Future<void> _loadFromDisk() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      isDarkMode = prefs.getBool('isDarkMode') ?? true;
      totalStudySeconds = prefs.getInt('totalStudySeconds') ?? 0;
      customTargetName = prefs.getString('customTargetName') ?? '';
      customTargetHours = prefs.getDouble('customTargetHours') ?? 0;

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
              title: map['title'] as String,
              subject: map['subject'] as String? ?? 'General',
              note: map['note'] as String? ?? '',
            );
          }));
      }

      notifyListeners();
    } catch (_) {
      // Keep clean 0 state if storage cannot be read
    }
  }

  Future<void> _saveToDisk() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isDarkMode', isDarkMode);
      await prefs.setInt('totalStudySeconds', totalStudySeconds);
      await prefs.setString('customTargetName', customTargetName);
      await prefs.setDouble('customTargetHours', customTargetHours);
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
                    'title': l.title,
                    'subject': l.subject,
                    'note': l.note,
                  })
              .toList(),
        ),
      );
    } catch (_) {
      // Ignore storage errors silently
    }
  }

  void setCustomTarget(String name, double hours) {
    customTargetName = name.trim();
    customTargetHours = hours > 0 ? hours : 0;
    _saveToDisk();
    notifyListeners();
  }

  void setSessionTargetMinutes(int minutes) {
    _ticker?.cancel();
    isTimerRunning = false;
    _lastTickTime = null;
    _sessionCountedForCurrentRun = false;

    if (minutes <= 0) {
      isCountdownMode = false;
      totalPeriodSeconds = 0;
      remainingSeconds = 0;
      elapsedStopwatchSeconds = 0;
    } else {
      isCountdownMode = true;
      totalPeriodSeconds = minutes * 60;
      remainingSeconds = minutes * 60;
      elapsedStopwatchSeconds = 0;
    }
    notifyListeners();
  }

  Future<void> resetAllProgress() async {
    _ticker?.cancel();
    isTimerRunning = false;
    _lastTickTime = null;
    isCountdownMode = false;
    totalPeriodSeconds = 0;
    remainingSeconds = 0;
    elapsedStopwatchSeconds = 0;
    _sessionCountedForCurrentRun = false;
    totalStudySeconds = 0;
    customTargetName = '';
    customTargetHours = 0;
    _dailyFocusSeconds.clear();
    _dailySessions.clear();
    tasks.clear();
    lectures.clear();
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
    isCountdownMode = true;
    totalPeriodSeconds = minutes * 60;
    remainingSeconds = minutes * 60;
    elapsedStopwatchSeconds = 0;
    _sessionCountedForCurrentRun = false;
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

    if (overlayMode == TimerOverlayMode.hidden) {
      overlayMode = TimerOverlayMode.card;
    }
    if (isCountdownMode && remainingSeconds <= 0 && totalPeriodSeconds > 0) {
      remainingSeconds = totalPeriodSeconds;
      _sessionCountedForCurrentRun = false;
    }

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

      final today = _todayKey();

      if (isCountdownMode) {
        final applied = delta > remainingSeconds ? remainingSeconds : delta;
        remainingSeconds -= applied;
        totalStudySeconds += applied;
        _dailyFocusSeconds[today] = (_dailyFocusSeconds[today] ?? 0) + applied;

        if (!_sessionCountedForCurrentRun &&
            (totalPeriodSeconds - remainingSeconds) >= 60) {
          _dailySessions[today] = (_dailySessions[today] ?? 0) + 1;
          _sessionCountedForCurrentRun = true;
        }

        if (remainingSeconds <= 0) {
          if (!_sessionCountedForCurrentRun) {
            _dailySessions[today] = (_dailySessions[today] ?? 0) + 1;
            _sessionCountedForCurrentRun = true;
          }
          _ticker?.cancel();
          isTimerRunning = false;
          _lastTickTime = null;
          _saveToDisk();
        }
      } else {
        elapsedStopwatchSeconds += delta;
        totalStudySeconds += delta;
        _dailyFocusSeconds[today] = (_dailyFocusSeconds[today] ?? 0) + delta;

        if (!_sessionCountedForCurrentRun && elapsedStopwatchSeconds >= 60) {
          _dailySessions[today] = (_dailySessions[today] ?? 0) + 1;
          _sessionCountedForCurrentRun = true;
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
    if (isCountdownMode) {
      remainingSeconds += 120;
      totalPeriodSeconds += 120;
    } else {
      isCountdownMode = true;
      totalPeriodSeconds = 120;
      remainingSeconds = 120;
      elapsedStopwatchSeconds = 0;
    }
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

  void deleteTask(String id) {
    tasks.removeWhere((t) => t.id == id);
    _saveToDisk();
    notifyListeners();
  }

  void addLecture({
    required String title,
    required String subject,
    required String note,
  }) {
    if (title.trim().isEmpty) return;
    lectures.add(
      SavedLecture(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: title.trim(),
        subject: subject.trim().isEmpty ? 'General' : subject.trim(),
        note: note.trim(),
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
    _sessionCountedForCurrentRun = false;
    if (isCountdownMode) {
      remainingSeconds = totalPeriodSeconds;
    } else {
      elapsedStopwatchSeconds = 0;
    }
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
