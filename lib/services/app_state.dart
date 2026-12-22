import 'dart:async';
import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/models/study_models.dart';

enum AppDestination { dashboard, idnfls, youtube, leaderboard, settings }

enum TimerOverlayMode { hidden, pill, card, fullscreen }

class AppState extends ChangeNotifier {
  bool isDarkMode = true;
  AppDestination currentDestination = AppDestination.dashboard;

  // Study statistics (34h 21m = 2061 minutes)
  int totalStudyMinutes = 34 * 60 + 21;
  int selectedDayIndex = 5; // Friday 18th
  DashboardSettings settings = const DashboardSettings();

  // Timer & Floating Widget state
  TimerOverlayMode overlayMode = TimerOverlayMode.pill;
  bool isTimerRunning = false;
  int totalPeriodSeconds = 25 * 60;
  int remainingSeconds = 12 * 60 + 29; // 00:12:29
  int _elapsedTickCounter = 0;
  Timer? _ticker;

  // Focus Music
  String selectedFocusMusic = AppConstants.focusMusicTracks.first;
  bool isFocusMusicPlaying = false;

  // Study Checklist Tasks
  final List<StudyTask> tasks = [
    StudyTask(id: '1', title: 'Kinematics 2D Practice', isCompleted: true),
    StudyTask(id: '2', title: 'NLM study from HC Verma', isCompleted: true),
    StudyTask(id: '3', title: 'Biomolecules Protein', isCompleted: false),
    StudyTask(id: '4', title: 'Mole Concept Revision', isCompleted: false),
  ];

  // Weekly Overview Data (7 Days)
  final List<DayStudyStats> weeklyStats = const [
    DayStudyStats(
      dayLetter: 'S',
      dayNumber: 13,
      focusHours: 3.5,
      screenHours: 2.1,
      completedSessions: 5,
      topPercentile: 18,
    ),
    DayStudyStats(
      dayLetter: 'M',
      dayNumber: 14,
      focusHours: 4.2,
      screenHours: 1.9,
      completedSessions: 6,
      topPercentile: 14,
    ),
    DayStudyStats(
      dayLetter: 'T',
      dayNumber: 15,
      focusHours: 2.8,
      screenHours: 2.5,
      completedSessions: 4,
      topPercentile: 22,
    ),
    DayStudyStats(
      dayLetter: 'W',
      dayNumber: 16,
      focusHours: 5.0,
      screenHours: 1.2,
      completedSessions: 8,
      topPercentile: 8,
    ),
    DayStudyStats(
      dayLetter: 'T',
      dayNumber: 17,
      focusHours: 3.1,
      screenHours: 1.8,
      completedSessions: 5,
      topPercentile: 15,
    ),
    DayStudyStats(
      dayLetter: 'F',
      dayNumber: 18,
      focusHours: 2.0,
      screenHours: 1.4,
      completedSessions: 4,
      topPercentile: 12,
    ),
    DayStudyStats(
      dayLetter: 'S',
      dayNumber: 19,
      focusHours: 1.5,
      screenHours: 1.0,
      completedSessions: 2,
      topPercentile: 26,
    ),
  ];

  // Last 20 Days Smooth Performance Data
  final List<PerformancePoint> performanceData = const [
    PerformancePoint(label: '28', focusHours: 1.2, screenHours: 9.5),
    PerformancePoint(label: '29', focusHours: 1.9, screenHours: 13.4),
    PerformancePoint(label: '30', focusHours: 1.1, screenHours: 6.2),
    PerformancePoint(label: '1', focusHours: 2.0, screenHours: 4.0),
    PerformancePoint(label: '2', focusHours: 2.8, screenHours: 4.3),
    PerformancePoint(label: '3', focusHours: 3.6, screenHours: 7.5),
    PerformancePoint(label: '4', focusHours: 4.9, screenHours: 3.4),
    PerformancePoint(label: '5', focusHours: 3.8, screenHours: 2.2),
    PerformancePoint(label: '6', focusHours: 2.6, screenHours: 5.2),
    PerformancePoint(label: '7', focusHours: 3.2, screenHours: 3.1),
    PerformancePoint(label: '8', focusHours: 3.9, screenHours: 3.8),
    PerformancePoint(label: '9', focusHours: 5.0, screenHours: 3.3),
    PerformancePoint(label: '10', focusHours: 4.4, screenHours: 3.1),
    PerformancePoint(label: '11', focusHours: 6.0, screenHours: 2.8),
    PerformancePoint(label: '12', focusHours: 7.0, screenHours: 2.4),
    PerformancePoint(label: '13', focusHours: 7.2, screenHours: 2.7),
    PerformancePoint(label: '14', focusHours: 7.5, screenHours: 2.1),
    PerformancePoint(label: '15', focusHours: 8.6, screenHours: 1.8),
    PerformancePoint(label: '16', focusHours: 9.2, screenHours: 1.6),
    PerformancePoint(label: '17', focusHours: 10.1, screenHours: 1.4),
  ];

  final List<LeaderboardEntry> leaderboardEntries = const [
    LeaderboardEntry(name: 'Aarav K.', studyTime: '58h 10m', topPercentile: 1),
    LeaderboardEntry(name: 'Diya M.', studyTime: '52h 45m', topPercentile: 3),
    LeaderboardEntry(name: 'Rohan S.', studyTime: '47h 20m', topPercentile: 6),
    LeaderboardEntry(
      name: 'You',
      studyTime: '34h 21m',
      topPercentile: 12,
      isCurrentUser: true,
    ),
    LeaderboardEntry(name: 'Kabir T.', studyTime: '31h 05m', topPercentile: 18),
    LeaderboardEntry(name: 'Ananya P.', studyTime: '28h 40m', topPercentile: 24),
  ];

  DayStudyStats get selectedDay => weeklyStats[selectedDayIndex];

  double get totalStudyHours => totalStudyMinutes / 60.0;

  SwordMilestone get nextMilestone {
    for (final m in AppConstants.swordMilestones) {
      if (totalStudyHours < m.targetHours) return m;
    }
    return AppConstants.swordMilestones.last;
  }

  double get milestoneProgress {
    final target = nextMilestone.targetHours.toDouble();
    return (totalStudyHours / target).clamp(0.0, 1.0);
  }

  double get hoursRemainingForMilestone {
    return (nextMilestone.targetHours - totalStudyHours).clamp(0.0, 999.0);
  }

  double get timerProgress {
    if (totalPeriodSeconds <= 0) return 0;
    return (remainingSeconds / totalPeriodSeconds).clamp(0.0, 1.0);
  }

  String get formattedTotalStudyTime {
    final h = totalStudyMinutes ~/ 60;
    final m = totalStudyMinutes % 60;
    return '${h}h ${m}m';
  }

  String get formattedTimer {
    final hrs = (remainingSeconds ~/ 3600).toString().padLeft(2, '0');
    final mins = ((remainingSeconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final secs = (remainingSeconds % 60).toString().padLeft(2, '0');
    return '$hrs:$mins:$secs';
  }

  void toggleTheme() {
    isDarkMode = !isDarkMode;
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
    totalPeriodSeconds = minutes * 60;
    remainingSeconds = minutes * 60;
    overlayMode = TimerOverlayMode.card;
    currentDestination = AppDestination.dashboard;
    if (!isTimerRunning) {
      toggleTimerRunning();
    } else {
      notifyListeners();
    }
  }

  void toggleTimerRunning() {
    if (isTimerRunning) {
      _ticker?.cancel();
      isTimerRunning = false;
    } else {
      if (overlayMode == TimerOverlayMode.hidden) {
        overlayMode = TimerOverlayMode.card;
      }
      if (remainingSeconds <= 0) {
        remainingSeconds = totalPeriodSeconds;
      }
      isTimerRunning = true;
      _ticker?.cancel();
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (remainingSeconds > 0) {
          remainingSeconds--;
          _elapsedTickCounter++;
          if (_elapsedTickCounter >= 60) {
            _elapsedTickCounter = 0;
            totalStudyMinutes++;
          }
          notifyListeners();
        } else {
          _ticker?.cancel();
          isTimerRunning = false;
          notifyListeners();
        }
      });
    }
    notifyListeners();
  }

  void addTwoMinutes() {
    remainingSeconds += 120;
    totalPeriodSeconds += 120;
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
    notifyListeners();
  }

  void completeEmergencyStop() {
    _ticker?.cancel();
    isTimerRunning = false;
    remainingSeconds = totalPeriodSeconds;
    overlayMode = TimerOverlayMode.pill;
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
