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
typedef TaskList = List<StudyTask>;
typedef LectureList = List<SavedLecture>;
typedef SegmentList = List<PomodoroSegment>;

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

  String get subtitle {
    switch (this) {
      case StudyPlanType.focusBuilder:
        return 'Gentle ramp · 20m focus / 5m break';
      case StudyPlanType.focusDeveloper:
        return 'Steady rhythm · 25m focus / 5m break';
      case StudyPlanType.focusAchiever:
        return 'Deep immersion · 40m focus / 10m break';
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

  int get baseBreakMinutes => this == StudyPlanType.focusAchiever ? 10 : 5;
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

  const SavedLecture({
    required this.id,
    required this.link,
    required this.title,
    required this.subject,
    this.thumbnailUrl = '',
  });
}

class AppState extends ChangeNotifier {
  final Completer<void> _initCompleter = Completer<void>();
  final BlockerPlatform _blocker = BlockerPlatform();
  StreamSubscription<AuthState>? _authSub;
  bool _disposed = false;
  bool _handlingSegmentTransition = false;
  bool _syncingSessions = false;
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

  // Leaderboard
  LeaderboardList leaderboard = [];
  bool isLeaderboardLoading = false;
  String? leaderboardError;

  // Native permissions & app blocker (0 selected by default; locked during active sessions)
  bool hasUsagePermission = false;
  bool hasOverlayPermission = false;
  bool hasAccessibilityPermission = false;
  String lastForegroundPackage = '';
  bool isScreenTimeLoading = false;
  bool isLoadingApps = false;
  StringList selectedBlockedPackages = [];
  InstalledAppList installedApps = [];

  bool get canEditBlockedApps => !isTimerRunning;

  // Continuous multi-block Pomodoro state (default 2x: Focus -> Break -> Focus)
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
  int _unsavedTicks = 0;
  Timer? _ticker;

  /// True while a session is actively running or paused mid-session (locks total session time).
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

  String _dateKey(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  String _weekKey(DateTime dt) {
    final monday = dt.subtract(Duration(days: dt.weekday - 1));
    return _dateKey(DateTime(monday.year, monday.month, monday.day));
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
      await _blocker.setBlockedPackages(StringList.from(selectedBlockedPackages));
      await _blocker.setBlockingEnabled(enabled);
    } catch (_) {}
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
    _remoteFocusSeconds = 0;
    _remoteCompletedBlocks = 0;
    totalStudySeconds = 0;
    completedStudyBlocksTotal = 0;
    selectedDayIndex = 6;
    settings = const DashboardSettings();
    _dailyFocusSeconds.clear();
    _dailySessions.clear();
    _dailyCleanFocus.clear();
    _dailyTotalScreenMs.clear();
    _dailyDistractingMs.clear();
    _weeklyDistractingMsHistory.clear();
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

    account = UserAccount(
      userId: user.id,
      email: user.email ?? '',
      displayName: metaName.length >= 2
          ? metaName.substring(0, math.min(24, metaName.length))
          : '',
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
    _safeNotify();
  }

  Future<void> _hydrateFromSupabase(String userId) async {
    if (!AuthService.isInitialized || userId.isEmpty) return;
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
        final planIdx =
            ((ob['study_plan'] as num?)?.toInt() ?? studyPlan.index)
                .clamp(0, StudyPlanType.values.length - 1);
        studyPlan = StudyPlanType.values[planIdx];
        account = account.copyWith(birthYear: onboardingBirthYear);
        if (!hasSessionInProgress) {
          _configureDefaultPomodoro(blockCount: selectedBlockCount);
        }
      }

      final stats = await AuthService.fetchUserStats(userId);
      if (_activeUserId != userId) return;
      if (stats != null) {
        _remoteFocusSeconds = stats.totalFocusSeconds;
        _remoteCompletedBlocks = stats.completedBlocks;
      }
      await _saveUserToDisk();
    } catch (_) {}
  }

  /// Strictly excludes breaks, prevents overlap, <= 7 days old, no future end, 1..14400s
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

  /// Updates the user's Pomodoro level anytime from Settings.
  /// Returns true if applied immediately, or false if queued so an in-progress session keeps its total time.
  Future<bool> setStudyPlan(StudyPlanType plan) async {
    studyPlan = plan;
    final appliedNow = !hasSessionInProgress;
    if (appliedNow) {
      _configureDefaultPomodoro(blockCount: selectedBlockCount);
    }
    await _saveUserToDisk();
    _safeNotify();

    if (AuthService.isInitialized && _activeUserId.isNotEmpty) {
      try {
        await AuthService.updateStudyPreferences(
          userId: _activeUserId,
          studyPlan: plan.index,
        );
      } catch (_) {}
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
    required String birthDob,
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
    final birthYear = parseBirthYearFromDob(birthDob);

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
    if (initialBlockedPackages != null) {
      selectedBlockedPackages = StringList.from(initialBlockedPackages);
    }

    account = account.copyWith(
      displayName: cleanName,
      dob: birthDob.trim(),
      birthYear: birthYear,
      currentClass: currentClass,
      board: board,
      parentEmail: parentEmail.trim(),
    );

    _configureDefaultPomodoro(blockCount: selectedBlockCount);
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
      } catch (_) {}
      await refreshLeaderboard();
    }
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

  Future<void> updateParentEmail(String parentEmail) async {
    account = account.copyWith(parentEmail: parentEmail.trim());
    await _saveUserToDisk();
    _safeNotify();
  }

  Future<void> signOut() async {
    try {
      await AuthService.signOut();
    } catch (_) {}
    _clearInMemoryUserData();
    _safeNotify();
  }

  // Pomodoro level calculation helpers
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

  int get currentStreak => _computeCurrentStreak(DateTime.now());

  int get bestFocusStreak => _computeBestStreak(
        _dailySessions.keys
            .where((k) =>
                (_dailySessions[k] ?? 0) > 0 ||
                (_dailyFocusSeconds[k] ?? 0) >= 60)
            .toSet(),
      );

  /// Eternal Sword Requirement 2: distinct calendar weeks with consistent study activity
  int get consistentStudyWeeksCount {
    final weeks = <String>{};
    for (final k in {..._dailyFocusSeconds.keys, ..._dailySessions.keys}) {
      if ((_dailySessions[k] ?? 0) > 0 || (_dailyFocusSeconds[k] ?? 0) >= 60) {
        final dt = DateTime.tryParse(k);
        if (dt != null) weeks.add(_weekKey(dt));
      }
    }
    return weeks.length;
  }

  /// Eternal Sword Requirement 3: weeks with distracting-app usage strictly below 9 hours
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
    return List.generate(14, (i) {
      final date = now.subtract(Duration(days: 13 - i));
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
    final date =
        DateTime.now().subtract(Duration(days: 6 - selectedDayIndex.clamp(0, 6)));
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
  }

  /// Returns true if applied immediately, or false if queued so an active/paused session keeps its total time.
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
    _safeNotify();
  }

  Future<void> requestUsageAccess() => NativeBridge.openUsageSettings();
  Future<void> requestOverlayAccess() => NativeBridge.openOverlaySettings();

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

  /// Strictly locked while any session (focus or break inside a session) is active!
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

      while (isTimerRunning && activeSegmentEndEpochMs > 0) {
        final remMs = activeSegmentEndEpochMs - nowMs;
        if (remMs > 0) {
          final newRemSec = (remMs / 1000).ceil();
          final progressed = math.max(0, segmentRemainingSeconds - newRemSec);
          if (!currentSegment.isBreak && progressed > 0) {
            totalStudySeconds += progressed;
            _dailyFocusSeconds[today] =
                (_dailyFocusSeconds[today] ?? 0) + progressed;
          }
          segmentRemainingSeconds = newRemSec;
          break;
        } else {
          final seg = currentSegment;
          if (!seg.isBreak) {
            final leftover = math.max(0, segmentRemainingSeconds);
            totalStudySeconds += leftover;
            _dailyFocusSeconds[today] =
                (_dailyFocusSeconds[today] ?? 0) + leftover;
            _dailySessions[today] = (_dailySessions[today] ?? 0) + 1;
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
            _configureDefaultPomodoro();
            break;
          }
        }
      }

      if (isTimerRunning) {
        _startTickerLoop();
        _syncNativeTimerAndOverlay();
      }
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
      selectedFocusMusic = prefs.getString(_k('selectedFocusMusic')) ??
          AppConstants.focusMusicTracks.first;
      focusAudioVolume = prefs.getDouble(_k('focusAudioVolume')) ?? 0.65;

      final acctJson = prefs.getString(_k('userAccount'));
      if (acctJson != null) {
        final stored = UserAccount.fromMap(
          JsonMap.from(jsonDecode(acctJson) as Map),
        );
        account = stored.copyWith(
          userId: _activeUserId,
          email: account.email.isNotEmpty ? account.email : stored.email,
          isSignedIn: true,
        );
      }

      // Defaults strictly empty (0 selected) unless user picks apps!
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
            );
          }));
      }

      final segsJson = prefs.getString(_k('activeSegments'));
      if (segsJson != null) {
        final d = jsonDecode(segsJson) as List<dynamic>;
        activeSegments =
            d.map((e) => PomodoroSegment.fromMap(JsonMap.from(e as Map))).toList();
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
    } catch (_) {}
  }

  void _syncNativeTimerAndOverlay() {
    unawaited(_pushBlockerConfig(enabled: _shouldBlockNow));
    if (!isTimerRunning || activeSegmentEndEpochMs <= 0) {
      NativeBridge.stopTimerService();
      NativeBridge.hideOverlay();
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
      // Break time is strictly EXCLUDED from focus time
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
            unawaited(syncPendingSessions());
          }
          // Seamlessly advance Focus -> Break -> Focus across entire session!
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

    await NativeBridge.requestNotificationPermission();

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
    _dailyFocusSeconds.clear();
    _dailySessions.clear();
    _dailyCleanFocus.clear();
    _weeklyDistractingMsHistory.clear();
    tasks.clear();
    lectures.clear();
    _configureDefaultPomodoro();
    await _saveUserToDisk();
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

  void updateSettings(DashboardSettings updated) {
    settings = updated;
    if (!updated.enableSystemOverlay) {
      NativeBridge.hideOverlay();
    } else if (isTimerRunning && hasOverlayPermission) {
      _syncNativeTimerAndOverlay();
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
  }) {
    final cleanLink = link.trim();
    if (cleanLink.isEmpty) return;
    lectures.add(SavedLecture(
      id: AuthService.generateUuidV4(),
      link: cleanLink,
      title: title.trim().isNotEmpty ? title.trim() : cleanLink,
      subject: subject.trim(),
      thumbnailUrl: thumbnailUrl.trim(),
    ));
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
