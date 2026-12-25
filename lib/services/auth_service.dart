import 'dart:convert';
import 'dart:math';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:riodart/models/study_models.dart';

typedef JsonMap = Map<String, dynamic>;
typedef StringSet = Set<String>;
typedef LeaderboardList = List<LeaderboardRow>;

class SupabaseConfig {
  SupabaseConfig._();

  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String publishableKey = String.fromEnvironment('SUPABASE_KEY');
  static const String redirectUrl =
      'com.darkvoyagerlabs.riodart://login-callback';

  static bool get isConfigured => url.isNotEmpty && publishableKey.isNotEmpty;
}

class SecureLocalStorage extends LocalStorage {
  static const String _sessionKey = 'riodart_supabase_session';
  final FlutterSecureStorage _storage;

  SecureLocalStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  static Future<void> clearPersistedSession() async {
    const storage = FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true),
    );
    try {
      await storage.delete(key: _sessionKey);
    } catch (_) {}
  }

  @override
  Future<void> initialize() async {}

  @override
  Future<String?> accessToken() => _storage.read(key: _sessionKey);

  @override
  Future<bool> hasAccessToken() => _storage.containsKey(key: _sessionKey);

  @override
  Future<void> persistSession(String persistSessionString) =>
      _storage.write(key: _sessionKey, value: persistSessionString);

  @override
  Future<void> removePersistedSession() => _storage.delete(key: _sessionKey);
}

class RemoteStats {
  final int totalFocusSeconds;
  final int completedBlocks;

  const RemoteStats({
    required this.totalFocusSeconds,
    required this.completedBlocks,
  });
}

class RemoteJourneyState {
  final int? studyPlanIndex;
  final int studyDays;
  final int lastMilestone;

  const RemoteJourneyState({
    this.studyPlanIndex,
    this.studyDays = 0,
    this.lastMilestone = 0,
  });
}

class DeleteAccountResult {
  final bool deletedFromAuth;
  final String? error;

  const DeleteAccountResult({
    required this.deletedFromAuth,
    this.error,
  });
}

class AuthService {
  AuthService._();

  static bool _ready = false;
  static bool get isInitialized => _ready;

  static Future<void> initialize() async {
    if (_ready || !SupabaseConfig.isConfigured) return;
    await Supabase.initialize(
      url: SupabaseConfig.url,
      anonKey: SupabaseConfig.publishableKey,
      authOptions: FlutterAuthClientOptions(
        localStorage: SecureLocalStorage(),
        authFlowType: AuthFlowType.pkce,
      ),
    );
    _ready = true;
  }

  static SupabaseClient get client => Supabase.instance.client;
  static Session? get currentSession =>
      _ready ? client.auth.currentSession : null;
  static User? get currentUser => _ready ? client.auth.currentUser : null;

  static Stream<AuthState> get authStateChanges =>
      _ready ? client.auth.onAuthStateChange : const Stream<AuthState>.empty();

  static bool isValidEmail(String email) {
    final trimmed = email.trim();
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmed);
  }

  static bool isValidPassword(String password) => password.length >= 8;

  static bool isValidDisplayName(String name) {
    final len = name.trim().length;
    return len >= 2 && len <= 24;
  }

  static String generateUuidV4() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int start, int end) => bytes
        .sublist(start, end)
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-${hex(8, 10)}-${hex(10, 16)}';
  }

  static Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    return client.auth.signUp(
      email: email.trim(),
      password: password,
      data: displayName != null && isValidDisplayName(displayName)
          ? {'display_name': displayName.trim()}
          : null,
    );
  }

  static Future<AuthResponse> verifyEmailCode({
    required String email,
    required String code,
    required OtpType type,
  }) async {
    return client.auth.verifyOTP(
      email: email.trim(),
      token: code.trim(),
      type: type,
    );
  }

  static Future<void> resendSignupCode(String email) async {
    await client.auth.resend(
      type: OtpType.signup,
      email: email.trim(),
    );
  }

  static Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  static Future<void> sendPasswordResetCode(String email) async {
    await client.auth.resetPasswordForEmail(email.trim());
  }

  static Future<void> verifyRecoveryAndSetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    await client.auth.verifyOTP(
      email: email.trim(),
      token: code.trim(),
      type: OtpType.recovery,
    );
    await client.auth.updateUser(UserAttributes(password: newPassword));
  }

  static Future<bool> signInWithGoogle() async {
    return client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: SupabaseConfig.redirectUrl,
    );
  }

  static Future<void> signOut() async {
    if (!_ready) {
      await SecureLocalStorage.clearPersistedSession();
      return;
    }
    try {
      await client.auth.signOut();
    } finally {
      await SecureLocalStorage.clearPersistedSession();
    }
  }

  static Future<void> wipeLocalSession() =>
      SecureLocalStorage.clearPersistedSession();

  static Future<JsonMap?> fetchProfile(String userId) async {
    if (!_ready || userId.isEmpty) return null;
    final res = await client
        .from('profiles')
        .select('display_name, show_on_leaderboard')
        .eq('id', userId)
        .maybeSingle();
    final map = res == null ? null : JsonMap.from(res);

    if (map != null) {
      try {
        final peRes = await client
            .from('profiles')
            .select('parent_email')
            .eq('id', userId)
            .maybeSingle();
        final pe = peRes?['parent_email']?.toString().trim() ?? '';
        if (pe.isNotEmpty) map['parent_email'] = pe;
      } catch (_) {}
    }
    return map;
  }

  /// Reads parent_email saved in Supabase Auth user_metadata (persists across logins/reinstalls).
  static Future<String> fetchUserMetadataParentEmail() async {
    if (!_ready) return '';
    final cached =
        (currentUser?.userMetadata?['parent_email']?.toString() ?? '').trim();
    if (isValidEmail(cached)) return cached;
    try {
      final res = await client.auth.getUser();
      final fresh =
          (res.user?.userMetadata?['parent_email']?.toString() ?? '').trim();
      if (isValidEmail(fresh)) return fresh;
    } catch (_) {}
    return '';
  }

  /// Saves parent_email to Supabase Auth user_metadata (no schema change needed)
  /// plus best-effort updates on onboarding/profiles if those columns exist.
  static Future<bool> saveParentEmail({
    required String userId,
    required String parentEmail,
  }) async {
    final clean = parentEmail.trim();
    if (!_ready || userId.isEmpty || !isValidEmail(clean)) return false;

    bool savedAny = false;
    try {
      await client.auth.updateUser(
        UserAttributes(data: {'parent_email': clean}),
      );
      savedAny = true;
    } catch (_) {}

    try {
      await client
          .from('onboarding')
          .update({'parent_email': clean})
          .eq('user_id', userId);
      savedAny = true;
    } catch (_) {}

    try {
      await client
          .from('profiles')
          .update({'parent_email': clean})
          .eq('id', userId);
      savedAny = true;
    } catch (_) {}

    return savedAny;
  }

  /// Reads long-term journey state (plan choice 0..3, study days, last milestone) from user_metadata.
  static Future<RemoteJourneyState> fetchJourneyMetadata() async {
    if (!_ready) return const RemoteJourneyState();
    Map<String, dynamic>? meta = currentUser?.userMetadata;
    if (meta == null ||
        (!meta.containsKey('study_plan') &&
            !meta.containsKey('journey_study_days'))) {
      try {
        final res = await client.auth.getUser();
        meta = res.user?.userMetadata ?? meta;
      } catch (_) {}
    }
    if (meta == null) return const RemoteJourneyState();
    final planIdx = (meta['study_plan'] as num?)?.toInt();
    final days = (meta['journey_study_days'] as num?)?.toInt() ?? 0;
    final ms = (meta['journey_last_milestone'] as num?)?.toInt() ?? 0;
    return RemoteJourneyState(
      studyPlanIndex:
          planIdx != null && planIdx >= 0 && planIdx <= 3 ? planIdx : null,
      studyDays: days < 0 ? 0 : days,
      lastMilestone: ms < 0 ? 0 : ms,
    );
  }

  /// Persists the exact plan choice (0..3), cumulative study days, and last auto-promoted milestone
  /// to Supabase Auth user_metadata and the onboarding table.
  static Future<bool> saveJourneyState({
    required String userId,
    required int studyPlanIndex,
    required int journeyStudyDays,
    required int journeyLastMilestone,
  }) async {
    if (!_ready || userId.isEmpty) return false;
    final exactPlan = studyPlanIndex.clamp(0, 3);
    final clampedDbPlan = studyPlanIndex.clamp(0, 2);
    final safeDays = journeyStudyDays < 0 ? 0 : journeyStudyDays;
    final safeMilestone = journeyLastMilestone < 0 ? 0 : journeyLastMilestone;

    bool savedAny = false;
    try {
      await client.auth.updateUser(
        UserAttributes(
          data: {
            'study_plan': exactPlan,
            'journey_study_days': safeDays,
            'journey_last_milestone': safeMilestone,
          },
        ),
      );
      savedAny = true;
    } catch (_) {}

    // Safe onboarding update compatible with either 0..2 or 0..3 DB constraints
    try {
      await client
          .from('onboarding')
          .update({'study_plan': exactPlan})
          .eq('user_id', userId);
      savedAny = true;
    } catch (_) {
      try {
        await client
            .from('onboarding')
            .update({'study_plan': clampedDbPlan})
            .eq('user_id', userId);
        savedAny = true;
      } catch (_) {}
    }

    // Optional journey columns (requires the SQL snippet above; silently skipped otherwise)
    try {
      await client.from('onboarding').update({
        'journey_study_days': safeDays,
        'journey_last_milestone': safeMilestone,
      }).eq('user_id', userId);
    } catch (_) {}

    return savedAny;
  }

  static Future<void> updateProfile({
    required String userId,
    String? displayName,
    bool? showOnLeaderboard,
  }) async {
    if (!_ready || userId.isEmpty) return;
    final JsonMap payload = {};
    if (displayName != null) {
      final clean = displayName.trim();
      if (!isValidDisplayName(clean)) {
        throw const FormatException('Display name must be 2 to 24 characters.');
      }
      payload['display_name'] = clean;
    }
    if (showOnLeaderboard != null) {
      payload['show_on_leaderboard'] = showOnLeaderboard;
    }
    if (payload.isEmpty) return;
    await client.from('profiles').update(payload).eq('id', userId);
  }

  static Future<JsonMap?> fetchOnboarding(String userId) async {
    if (!_ready || userId.isEmpty) return null;
    final res = await client
        .from('onboarding')
        .select()
        .eq('user_id', userId)
        .maybeSingle();
    return res == null ? null : JsonMap.from(res);
  }

  /// Note: birth_year keeps a safe fallback (2008) in case the DB column is NOT NULL.
  static Future<void> upsertOnboarding({
    required String userId,
    required String heardFrom,
    required int birthYear,
    required List<String> exams,
    required String studyFrequency,
    required String singleGoDuration,
    required List<String> distractions,
    required String phoneUsage,
    required int dailyGoalHours,
    required int studyPlan,
  }) async {
    if (!_ready || userId.isEmpty) return;
    await client.from('onboarding').upsert(
      {
        'user_id': userId,
        'heard_from': heardFrom,
        'birth_year': birthYear > 0 ? birthYear : 2008,
        'exams': exams,
        'study_frequency': studyFrequency,
        'single_go_duration': singleGoDuration,
        'distractions': distractions,
        'phone_usage': phoneUsage,
        'daily_goal_hours': dailyGoalHours.clamp(1, 24),
        'study_plan': studyPlan.clamp(0, 2),
      },
      onConflict: 'user_id',
    );
  }

  static Future<void> updateStudyPreferences({
    required String userId,
    int? studyPlan,
    int? dailyGoalHours,
  }) async {
    if (!_ready || userId.isEmpty) return;
    final JsonMap payload = {};
    if (studyPlan != null) payload['study_plan'] = studyPlan.clamp(0, 2);
    if (dailyGoalHours != null) {
      payload['daily_goal_hours'] = dailyGoalHours.clamp(1, 24);
    }
    if (payload.isEmpty) return;
    await client.from('onboarding').update(payload).eq('user_id', userId);
  }

  static Future<RemoteStats?> fetchUserStats(String userId) async {
    if (!_ready || userId.isEmpty) return null;
    final res = await client
        .from('user_stats')
        .select('total_focus_seconds, completed_blocks')
        .eq('user_id', userId)
        .maybeSingle();
    if (res == null) return null;
    return RemoteStats(
      totalFocusSeconds: (res['total_focus_seconds'] as num?)?.toInt() ?? 0,
      completedBlocks: (res['completed_blocks'] as num?)?.toInt() ?? 0,
    );
  }

  /// Fetches up to 365 days of focus sessions to populate Weekly Rhythm, 14-day chart,
  /// streak break checks, and cumulative study-day journey progress.
  static Future<List<FocusSessionEntry>> fetchRecentFocusSessions(
    String userId, {
    int days = 365,
  }) async {
    if (!_ready || userId.isEmpty) return [];
    final cutoff = DateTime.now().toUtc().subtract(Duration(days: days));
    List<dynamic> rows;
    try {
      rows = await client
          .from('focus_sessions')
          .select('*')
          .eq('user_id', userId)
          .gte('started_at', cutoff.toIso8601String())
          .order('started_at', ascending: false)
          .limit(1000);
    } catch (_) {
      rows = await client
          .from('focus_sessions')
          .select('*')
          .eq('user_id', userId)
          .limit(1000);
    }

    final out = <FocusSessionEntry>[];
    for (final raw in rows) {
      if (raw is! Map) continue;
      final m = JsonMap.from(raw);
      final id = m['id']?.toString() ?? '';
      final startedRaw = (m['started_at'] ??
              m['started_at_utc'] ??
              m['created_at'] ??
              '')
          .toString();
      final started = DateTime.tryParse(startedRaw)?.toUtc();
      final dur = (m['duration_seconds'] as num?)?.toInt() ??
          (m['duration'] as num?)?.toInt() ??
          0;
      if (started == null || dur <= 0) continue;
      if (started.isBefore(cutoff)) continue;
      out.add(FocusSessionEntry(
        id: id,
        userId: userId,
        startedAtUtc: started,
        durationSeconds: dur.clamp(1, 14400),
        completed: m['completed'] as bool? ?? true,
        synced: true,
      ));
    }
    return out;
  }

  static Future<StringSet> syncFocusSessions(
      List<FocusSessionEntry> candidates) async {
    if (!_ready || candidates.isEmpty) return {};
    final nowUtc = DateTime.now().toUtc();
    final cutoff = nowUtc.subtract(const Duration(days: 7));

    final valid = candidates.where((s) {
      if (s.id.isEmpty || s.userId.isEmpty) return false;
      if (s.durationSeconds < 1 || s.durationSeconds > 14400) return false;
      if (s.startedAtUtc.isBefore(cutoff)) return false;
      if (s.endedAtUtc.isAfter(nowUtc)) return false;
      return true;
    }).toList();

    if (valid.isEmpty) return {};

    await client.from('focus_sessions').upsert(
          valid.map((s) => s.toSupabaseMap()).toList(),
          onConflict: 'id',
          ignoreDuplicates: true,
        );
    return valid.map((s) => s.id).toSet();
  }

  static Future<LeaderboardList> fetchLeaderboard({int maxRows = 50}) async {
    if (!_ready) return [];
    final res =
        await client.rpc('get_leaderboard', params: {'max_rows': maxRows});
    if (res is! List) return [];
    return res
        .whereType()
        .map((m) => LeaderboardRow.fromMap(JsonMap.from(m)))
        .toList();
  }

  /// Deletes the current user's account from Supabase DB & Auth (via `delete_user_account` RPC).
  /// Falls back to removing owned table rows and clearing metadata if RPC isn't installed yet.
  static Future<DeleteAccountResult> deleteAccount(String userId) async {
    if (!_ready || userId.isEmpty) {
      await SecureLocalStorage.clearPersistedSession();
      return const DeleteAccountResult(deletedFromAuth: false);
    }

    bool deletedFromAuth = false;
    try {
      await client.rpc('delete_user_account');
      deletedFromAuth = true;
    } catch (_) {
      // Fallback cleanup across user-owned tables if delete_user_account() RPC isn't deployed
      for (final table in const [
        'focus_sessions',
        'force_exits',
        'onboarding',
        'user_stats',
      ]) {
        try {
          await client.from(table).delete().eq('user_id', userId);
        } catch (_) {}
      }
      try {
        await client.from('profiles').delete().eq('id', userId);
      } catch (_) {}
      try {
        await client.auth.updateUser(
          UserAttributes(
            data: {
              'parent_email': null,
              'study_plan': null,
              'journey_study_days': null,
              'journey_last_milestone': null,
              'display_name': null,
            },
          ),
        );
      } catch (_) {}
    }

    try {
      await client.auth.signOut();
    } catch (_) {}
    await SecureLocalStorage.clearPersistedSession();

    return DeleteAccountResult(deletedFromAuth: deletedFromAuth);
  }

  // ===== Server-Side Emergency Stop (never stores or logs codes) =====

  static String extractEdgeStatus(dynamic data) {
    if (data is Map) {
      return data['status']?.toString() ?? '';
    }
    if (data is String && data.trim().startsWith('{')) {
      try {
        final decoded = jsonDecode(data);
        if (decoded is Map) return decoded['status']?.toString() ?? '';
      } catch (_) {}
    }
    return '';
  }

  static Future<String> sendEmergencyStopCode(String parentEmail) async {
    final res = await client.functions.invoke(
      'emergency-stop',
      body: {
        'action': 'send',
        'parentEmail': parentEmail.trim(),
      },
    );
    return extractEdgeStatus(res.data);
  }

  static Future<String> verifyEmergencyStopCode(String code) async {
    final res = await client.functions.invoke(
      'emergency-stop',
      body: {
        'action': 'verify',
        'code': code.trim(),
      },
    );
    return extractEdgeStatus(res.data);
  }

  static Future<int> fetchForceExitsLeft() async {
    final res = await client.rpc('force_exits_left');
    return (res as num).toInt();
  }

  static Future<int> useForceExit({
    required String id,
    DateTime? usedAtUtc,
  }) async {
    final JsonMap params = {'p_id': id};
    if (usedAtUtc != null) {
      params['p_used_at'] = usedAtUtc.toUtc().toIso8601String();
    }
    final res = await client.rpc('use_force_exit', params: params);
    return (res as num).toInt();
  }

  static String friendlyError(Object e) {
    if (e is FormatException) return e.message;
    if (e is AuthException) return e.message;
    if (e is PostgrestException) return e.message;
    if (e is FunctionException) {
      final st = extractEdgeStatus(e.details);
      if (st.isNotEmpty) return st;
      return e.reasonPhrase ?? 'Server error. Please try again.';
    }
    final msg = e.toString().replaceFirst('Exception: ', '');
    if (msg.contains('SocketException') || msg.contains('Failed host lookup')) {
      return 'No internet connection. Check your network and try again.';
    }
    return msg;
  }
}
import 'dart:convert';
import 'dart:math';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:riodart/models/study_models.dart';

typedef JsonMap = Map<String, dynamic>;
typedef StringSet = Set<String>;
typedef LeaderboardList = List<LeaderboardRow>;

class SupabaseConfig {
  SupabaseConfig._();

  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String publishableKey = String.fromEnvironment('SUPABASE_KEY');
  static const String redirectUrl =
      'com.darkvoyagerlabs.riodart://login-callback';

  static bool get isConfigured => url.isNotEmpty && publishableKey.isNotEmpty;
}

class SecureLocalStorage extends LocalStorage {
  static const String _sessionKey = 'riodart_supabase_session';
  final FlutterSecureStorage _storage;

  SecureLocalStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  static Future<void> clearPersistedSession() async {
    const storage = FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true),
    );
    try {
      await storage.delete(key: _sessionKey);
    } catch (_) {}
  }

  @override
  Future<void> initialize() async {}

  @override
  Future<String?> accessToken() => _storage.read(key: _sessionKey);

  @override
  Future<bool> hasAccessToken() => _storage.containsKey(key: _sessionKey);

  @override
  Future<void> persistSession(String persistSessionString) =>
      _storage.write(key: _sessionKey, value: persistSessionString);

  @override
  Future<void> removePersistedSession() => _storage.delete(key: _sessionKey);
}

class RemoteStats {
  final int totalFocusSeconds;
  final int completedBlocks;

  const RemoteStats({
    required this.totalFocusSeconds,
    required this.completedBlocks,
  });
}

class RemoteJourneyState {
  final int? studyPlanIndex;
  final int studyDays;
  final int lastMilestone;

  const RemoteJourneyState({
    this.studyPlanIndex,
    this.studyDays = 0,
    this.lastMilestone = 0,
  });
}

class DeleteAccountResult {
  final bool deletedFromAuth;
  final String? error;

  const DeleteAccountResult({
    required this.deletedFromAuth,
    this.error,
  });
}

class AuthService {
  AuthService._();

  static bool _ready = false;
  static bool get isInitialized => _ready;

  static Future<void> initialize() async {
    if (_ready || !SupabaseConfig.isConfigured) return;
    await Supabase.initialize(
      url: SupabaseConfig.url,
      anonKey: SupabaseConfig.publishableKey,
      authOptions: FlutterAuthClientOptions(
        localStorage: SecureLocalStorage(),
        authFlowType: AuthFlowType.pkce,
      ),
    );
    _ready = true;
  }

  static SupabaseClient get client => Supabase.instance.client;
  static Session? get currentSession =>
      _ready ? client.auth.currentSession : null;
  static User? get currentUser => _ready ? client.auth.currentUser : null;

  static Stream<AuthState> get authStateChanges =>
      _ready ? client.auth.onAuthStateChange : const Stream<AuthState>.empty();

  static bool isValidEmail(String email) {
    final trimmed = email.trim();
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmed);
  }

  static bool isValidPassword(String password) => password.length >= 8;

  static bool isValidDisplayName(String name) {
    final len = name.trim().length;
    return len >= 2 && len <= 24;
  }

  static String generateUuidV4() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int start, int end) => bytes
        .sublist(start, end)
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-${hex(8, 10)}-${hex(10, 16)}';
  }

  static Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    return client.auth.signUp(
      email: email.trim(),
      password: password,
      data: displayName != null && isValidDisplayName(displayName)
          ? {'display_name': displayName.trim()}
          : null,
    );
  }

  static Future<AuthResponse> verifyEmailCode({
    required String email,
    required String code,
    required OtpType type,
  }) async {
    return client.auth.verifyOTP(
      email: email.trim(),
      token: code.trim(),
      type: type,
    );
  }

  static Future<void> resendSignupCode(String email) async {
    await client.auth.resend(
      type: OtpType.signup,
      email: email.trim(),
    );
  }

  static Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  static Future<void> sendPasswordResetCode(String email) async {
    await client.auth.resetPasswordForEmail(email.trim());
  }

  static Future<void> verifyRecoveryAndSetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    await client.auth.verifyOTP(
      email: email.trim(),
      token: code.trim(),
      type: OtpType.recovery,
    );
    await client.auth.updateUser(UserAttributes(password: newPassword));
  }

  static Future<bool> signInWithGoogle() async {
    return client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: SupabaseConfig.redirectUrl,
    );
  }

  static Future<void> signOut() async {
    if (!_ready) {
      await SecureLocalStorage.clearPersistedSession();
      return;
    }
    try {
      await client.auth.signOut();
    } finally {
      await SecureLocalStorage.clearPersistedSession();
    }
  }

  static Future<void> wipeLocalSession() =>
      SecureLocalStorage.clearPersistedSession();

  static Future<JsonMap?> fetchProfile(String userId) async {
    if (!_ready || userId.isEmpty) return null;
    final res = await client
        .from('profiles')
        .select('display_name, show_on_leaderboard')
        .eq('id', userId)
        .maybeSingle();
    final map = res == null ? null : JsonMap.from(res);

    if (map != null) {
      try {
        final peRes = await client
            .from('profiles')
            .select('parent_email')
            .eq('id', userId)
            .maybeSingle();
        final pe = peRes?['parent_email']?.toString().trim() ?? '';
        if (pe.isNotEmpty) map['parent_email'] = pe;
      } catch (_) {}
    }
    return map;
  }

  /// Reads parent_email saved in Supabase Auth user_metadata (persists across logins/reinstalls).
  static Future<String> fetchUserMetadataParentEmail() async {
    if (!_ready) return '';
    final cached =
        (currentUser?.userMetadata?['parent_email']?.toString() ?? '').trim();
    if (isValidEmail(cached)) return cached;
    try {
      final res = await client.auth.getUser();
      final fresh =
          (res.user?.userMetadata?['parent_email']?.toString() ?? '').trim();
      if (isValidEmail(fresh)) return fresh;
    } catch (_) {}
    return '';
  }

  /// Saves parent_email to Supabase Auth user_metadata (no schema change needed)
  /// plus best-effort updates on onboarding/profiles if those columns exist.
  static Future<bool> saveParentEmail({
    required String userId,
    required String parentEmail,
  }) async {
    final clean = parentEmail.trim();
    if (!_ready || userId.isEmpty || !isValidEmail(clean)) return false;

    bool savedAny = false;
    try {
      await client.auth.updateUser(
        UserAttributes(data: {'parent_email': clean}),
      );
      savedAny = true;
    } catch (_) {}

    try {
      await client
          .from('onboarding')
          .update({'parent_email': clean})
          .eq('user_id', userId);
      savedAny = true;
    } catch (_) {}

    try {
      await client
          .from('profiles')
          .update({'parent_email': clean})
          .eq('id', userId);
      savedAny = true;
    } catch (_) {}

    return savedAny;
  }

  /// Reads long-term journey state (plan choice 0..3, study days, last milestone) from user_metadata.
  static Future<RemoteJourneyState> fetchJourneyMetadata() async {
    if (!_ready) return const RemoteJourneyState();
    Map<String, dynamic>? meta = currentUser?.userMetadata;
    if (meta == null ||
        (!meta.containsKey('study_plan') &&
            !meta.containsKey('journey_study_days'))) {
      try {
        final res = await client.auth.getUser();
        meta = res.user?.userMetadata ?? meta;
      } catch (_) {}
    }
    if (meta == null) return const RemoteJourneyState();
    final planIdx = (meta['study_plan'] as num?)?.toInt();
    final days = (meta['journey_study_days'] as num?)?.toInt() ?? 0;
    final ms = (meta['journey_last_milestone'] as num?)?.toInt() ?? 0;
    return RemoteJourneyState(
      studyPlanIndex:
          planIdx != null && planIdx >= 0 && planIdx <= 3 ? planIdx : null,
      studyDays: days < 0 ? 0 : days,
      lastMilestone: ms < 0 ? 0 : ms,
    );
  }

  /// Persists the exact plan choice (0..3), cumulative study days, and last auto-promoted milestone
  /// to Supabase Auth user_metadata and the onboarding table.
  static Future<bool> saveJourneyState({
    required String userId,
    required int studyPlanIndex,
    required int journeyStudyDays,
    required int journeyLastMilestone,
  }) async {
    if (!_ready || userId.isEmpty) return false;
    final exactPlan = studyPlanIndex.clamp(0, 3);
    final clampedDbPlan = studyPlanIndex.clamp(0, 2);
    final safeDays = journeyStudyDays < 0 ? 0 : journeyStudyDays;
    final safeMilestone = journeyLastMilestone < 0 ? 0 : journeyLastMilestone;

    bool savedAny = false;
    try {
      await client.auth.updateUser(
        UserAttributes(
          data: {
            'study_plan': exactPlan,
            'journey_study_days': safeDays,
            'journey_last_milestone': safeMilestone,
          },
        ),
      );
      savedAny = true;
    } catch (_) {}

    // Safe onboarding update compatible with either 0..2 or 0..3 DB constraints
    try {
      await client
          .from('onboarding')
          .update({'study_plan': exactPlan})
          .eq('user_id', userId);
      savedAny = true;
    } catch (_) {
      try {
        await client
            .from('onboarding')
            .update({'study_plan': clampedDbPlan})
            .eq('user_id', userId);
        savedAny = true;
      } catch (_) {}
    }

    // Optional journey columns (requires the SQL snippet above; silently skipped otherwise)
    try {
      await client.from('onboarding').update({
        'journey_study_days': safeDays,
        'journey_last_milestone': safeMilestone,
      }).eq('user_id', userId);
    } catch (_) {}

    return savedAny;
  }

  static Future<void> updateProfile({
    required String userId,
    String? displayName,
    bool? showOnLeaderboard,
  }) async {
    if (!_ready || userId.isEmpty) return;
    final JsonMap payload = {};
    if (displayName != null) {
      final clean = displayName.trim();
      if (!isValidDisplayName(clean)) {
        throw const FormatException('Display name must be 2 to 24 characters.');
      }
      payload['display_name'] = clean;
    }
    if (showOnLeaderboard != null) {
      payload['show_on_leaderboard'] = showOnLeaderboard;
    }
    if (payload.isEmpty) return;
    await client.from('profiles').update(payload).eq('id', userId);
  }

  static Future<JsonMap?> fetchOnboarding(String userId) async {
    if (!_ready || userId.isEmpty) return null;
    final res = await client
        .from('onboarding')
        .select()
        .eq('user_id', userId)
        .maybeSingle();
    return res == null ? null : JsonMap.from(res);
  }

  /// Note: birth_year keeps a safe fallback (2008) in case the DB column is NOT NULL.
  static Future<void> upsertOnboarding({
    required String userId,
    required String heardFrom,
    required int birthYear,
    required List<String> exams,
    required String studyFrequency,
    required String singleGoDuration,
    required List<String> distractions,
    required String phoneUsage,
    required int dailyGoalHours,
    required int studyPlan,
  }) async {
    if (!_ready || userId.isEmpty) return;
    await client.from('onboarding').upsert(
      {
        'user_id': userId,
        'heard_from': heardFrom,
        'birth_year': birthYear > 0 ? birthYear : 2008,
        'exams': exams,
        'study_frequency': studyFrequency,
        'single_go_duration': singleGoDuration,
        'distractions': distractions,
        'phone_usage': phoneUsage,
        'daily_goal_hours': dailyGoalHours.clamp(1, 24),
        'study_plan': studyPlan.clamp(0, 2),
      },
      onConflict: 'user_id',
    );
  }

  static Future<void> updateStudyPreferences({
    required String userId,
    int? studyPlan,
    int? dailyGoalHours,
  }) async {
    if (!_ready || userId.isEmpty) return;
    final JsonMap payload = {};
    if (studyPlan != null) payload['study_plan'] = studyPlan.clamp(0, 2);
    if (dailyGoalHours != null) {
      payload['daily_goal_hours'] = dailyGoalHours.clamp(1, 24);
    }
    if (payload.isEmpty) return;
    await client.from('onboarding').update(payload).eq('user_id', userId);
  }

  static Future<RemoteStats?> fetchUserStats(String userId) async {
    if (!_ready || userId.isEmpty) return null;
    final res = await client
        .from('user_stats')
        .select('total_focus_seconds, completed_blocks')
        .eq('user_id', userId)
        .maybeSingle();
    if (res == null) return null;
    return RemoteStats(
      totalFocusSeconds: (res['total_focus_seconds'] as num?)?.toInt() ?? 0,
      completedBlocks: (res['completed_blocks'] as num?)?.toInt() ?? 0,
    );
  }

  /// Fetches up to 365 days of focus sessions to populate Weekly Rhythm, 14-day chart,
  /// streak break checks, and cumulative study-day journey progress.
  static Future<List<FocusSessionEntry>> fetchRecentFocusSessions(
    String userId, {
    int days = 365,
  }) async {
    if (!_ready || userId.isEmpty) return [];
    final cutoff = DateTime.now().toUtc().subtract(Duration(days: days));
    List<dynamic> rows;
    try {
      rows = await client
          .from('focus_sessions')
          .select('*')
          .eq('user_id', userId)
          .gte('started_at', cutoff.toIso8601String())
          .order('started_at', ascending: false)
          .limit(1000);
    } catch (_) {
      rows = await client
          .from('focus_sessions')
          .select('*')
          .eq('user_id', userId)
          .limit(1000);
    }

    final out = <FocusSessionEntry>[];
    for (final raw in rows) {
      if (raw is! Map) continue;
      final m = JsonMap.from(raw);
      final id = m['id']?.toString() ?? '';
      final startedRaw = (m['started_at'] ??
              m['started_at_utc'] ??
              m['created_at'] ??
              '')
          .toString();
      final started = DateTime.tryParse(startedRaw)?.toUtc();
      final dur = (m['duration_seconds'] as num?)?.toInt() ??
          (m['duration'] as num?)?.toInt() ??
          0;
      if (started == null || dur <= 0) continue;
      if (started.isBefore(cutoff)) continue;
      out.add(FocusSessionEntry(
        id: id,
        userId: userId,
        startedAtUtc: started,
        durationSeconds: dur.clamp(1, 14400),
        completed: m['completed'] as bool? ?? true,
        synced: true,
      ));
    }
    return out;
  }

  static Future<StringSet> syncFocusSessions(
      List<FocusSessionEntry> candidates) async {
    if (!_ready || candidates.isEmpty) return {};
    final nowUtc = DateTime.now().toUtc();
    final cutoff = nowUtc.subtract(const Duration(days: 7));

    final valid = candidates.where((s) {
      if (s.id.isEmpty || s.userId.isEmpty) return false;
      if (s.durationSeconds < 1 || s.durationSeconds > 14400) return false;
      if (s.startedAtUtc.isBefore(cutoff)) return false;
      if (s.endedAtUtc.isAfter(nowUtc)) return false;
      return true;
    }).toList();

    if (valid.isEmpty) return {};

    await client.from('focus_sessions').upsert(
          valid.map((s) => s.toSupabaseMap()).toList(),
          onConflict: 'id',
          ignoreDuplicates: true,
        );
    return valid.map((s) => s.id).toSet();
  }

  static Future<LeaderboardList> fetchLeaderboard({int maxRows = 50}) async {
    if (!_ready) return [];
    final res =
        await client.rpc('get_leaderboard', params: {'max_rows': maxRows});
    if (res is! List) return [];
    return res
        .whereType()
        .map((m) => LeaderboardRow.fromMap(JsonMap.from(m)))
        .toList();
  }

  /// Deletes the current user's account from Supabase DB & Auth (via `delete_user_account` RPC).
  /// Falls back to removing owned table rows and clearing metadata if RPC isn't installed yet.
  static Future<DeleteAccountResult> deleteAccount(String userId) async {
    if (!_ready || userId.isEmpty) {
      await SecureLocalStorage.clearPersistedSession();
      return const DeleteAccountResult(deletedFromAuth: false);
    }

    bool deletedFromAuth = false;
    try {
      await client.rpc('delete_user_account');
      deletedFromAuth = true;
    } catch (_) {
      // Fallback cleanup across user-owned tables if delete_user_account() RPC isn't deployed
      for (final table in const [
        'focus_sessions',
        'force_exits',
        'onboarding',
        'user_stats',
      ]) {
        try {
          await client.from(table).delete().eq('user_id', userId);
        } catch (_) {}
      }
      try {
        await client.from('profiles').delete().eq('id', userId);
      } catch (_) {}
      try {
        await client.auth.updateUser(
          UserAttributes(
            data: {
              'parent_email': null,
              'study_plan': null,
              'journey_study_days': null,
              'journey_last_milestone': null,
              'display_name': null,
            },
          ),
        );
      } catch (_) {}
    }

    try {
      await client.auth.signOut();
    } catch (_) {}
    await SecureLocalStorage.clearPersistedSession();

    return DeleteAccountResult(deletedFromAuth: deletedFromAuth);
  }

  // ===== Server-Side Emergency Stop (never stores or logs codes) =====

  static String extractEdgeStatus(dynamic data) {
    if (data is Map) {
      return data['status']?.toString() ?? '';
    }
    if (data is String && data.trim().startsWith('{')) {
      try {
        final decoded = jsonDecode(data);
        if (decoded is Map) return decoded['status']?.toString() ?? '';
      } catch (_) {}
    }
    return '';
  }

  static Future<String> sendEmergencyStopCode(String parentEmail) async {
    final res = await client.functions.invoke(
      'emergency-stop',
      body: {
        'action': 'send',
        'parentEmail': parentEmail.trim(),
      },
    );
    return extractEdgeStatus(res.data);
  }

  static Future<String> verifyEmergencyStopCode(String code) async {
    final res = await client.functions.invoke(
      'emergency-stop',
      body: {
        'action': 'verify',
        'code': code.trim(),
      },
    );
    return extractEdgeStatus(res.data);
  }

  static Future<int> fetchForceExitsLeft() async {
    final res = await client.rpc('force_exits_left');
    return (res as num).toInt();
  }

  static Future<int> useForceExit({
    required String id,
    DateTime? usedAtUtc,
  }) async {
    final JsonMap params = {'p_id': id};
    if (usedAtUtc != null) {
      params['p_used_at'] = usedAtUtc.toUtc().toIso8601String();
    }
    final res = await client.rpc('use_force_exit', params: params);
    return (res as num).toInt();
  }

  static String friendlyError(Object e) {
    if (e is FormatException) return e.message;
    if (e is AuthException) return e.message;
    if (e is PostgrestException) return e.message;
    if (e is FunctionException) {
      final st = extractEdgeStatus(e.details);
      if (st.isNotEmpty) return st;
      return e.reasonPhrase ?? 'Server error. Please try again.';
    }
    final msg = e.toString().replaceFirst('Exception: ', '');
    if (msg.contains('SocketException') || msg.contains('Failed host lookup')) {
      return 'No internet connection. Check your network and try again.';
    }
    return msg;
  }
}
import 'dart:convert';
import 'dart:math';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:riodart/models/study_models.dart';

typedef JsonMap = Map<String, dynamic>;
typedef StringSet = Set<String>;
typedef LeaderboardList = List<LeaderboardRow>;

class SupabaseConfig {
  SupabaseConfig._();

  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String publishableKey = String.fromEnvironment('SUPABASE_KEY');
  static const String redirectUrl =
      'com.darkvoyagerlabs.riodart://login-callback';

  static bool get isConfigured => url.isNotEmpty && publishableKey.isNotEmpty;
}

class SecureLocalStorage extends LocalStorage {
  static const String _sessionKey = 'riodart_supabase_session';
  final FlutterSecureStorage _storage;

  SecureLocalStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  static Future<void> clearPersistedSession() async {
    const storage = FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true),
    );
    try {
      await storage.delete(key: _sessionKey);
    } catch (_) {}
  }

  @override
  Future<void> initialize() async {}

  @override
  Future<String?> accessToken() => _storage.read(key: _sessionKey);

  @override
  Future<bool> hasAccessToken() => _storage.containsKey(key: _sessionKey);

  @override
  Future<void> persistSession(String persistSessionString) =>
      _storage.write(key: _sessionKey, value: persistSessionString);

  @override
  Future<void> removePersistedSession() => _storage.delete(key: _sessionKey);
}

class RemoteStats {
  final int totalFocusSeconds;
  final int completedBlocks;

  const RemoteStats({
    required this.totalFocusSeconds,
    required this.completedBlocks,
  });
}

class RemoteJourneyState {
  final int? studyPlanIndex;
  final int studyDays;
  final int lastMilestone;

  const RemoteJourneyState({
    this.studyPlanIndex,
    this.studyDays = 0,
    this.lastMilestone = 0,
  });
}

class DeleteAccountResult {
  final bool deletedFromAuth;
  final String? error;

  const DeleteAccountResult({
    required this.deletedFromAuth,
    this.error,
  });
}

class AuthService {
  AuthService._();

  static bool _ready = false;
  static bool get isInitialized => _ready;

  static Future<void> initialize() async {
    if (_ready || !SupabaseConfig.isConfigured) return;
    await Supabase.initialize(
      url: SupabaseConfig.url,
      anonKey: SupabaseConfig.publishableKey,
      authOptions: FlutterAuthClientOptions(
        localStorage: SecureLocalStorage(),
        authFlowType: AuthFlowType.pkce,
      ),
    );
    _ready = true;
  }

  static SupabaseClient get client => Supabase.instance.client;
  static Session? get currentSession =>
      _ready ? client.auth.currentSession : null;
  static User? get currentUser => _ready ? client.auth.currentUser : null;

  static Stream<AuthState> get authStateChanges =>
      _ready ? client.auth.onAuthStateChange : const Stream<AuthState>.empty();

  static bool isValidEmail(String email) {
    final trimmed = email.trim();
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmed);
  }

  static bool isValidPassword(String password) => password.length >= 8;

  static bool isValidDisplayName(String name) {
    final len = name.trim().length;
    return len >= 2 && len <= 24;
  }

  static String generateUuidV4() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int start, int end) => bytes
        .sublist(start, end)
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-${hex(8, 10)}-${hex(10, 16)}';
  }

  static Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    return client.auth.signUp(
      email: email.trim(),
      password: password,
      data: displayName != null && isValidDisplayName(displayName)
          ? {'display_name': displayName.trim()}
          : null,
    );
  }

  static Future<AuthResponse> verifyEmailCode({
    required String email,
    required String code,
    required OtpType type,
  }) async {
    return client.auth.verifyOTP(
      email: email.trim(),
      token: code.trim(),
      type: type,
    );
  }

  static Future<void> resendSignupCode(String email) async {
    await client.auth.resend(
      type: OtpType.signup,
      email: email.trim(),
    );
  }

  static Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  static Future<void> sendPasswordResetCode(String email) async {
    await client.auth.resetPasswordForEmail(email.trim());
  }

  static Future<void> verifyRecoveryAndSetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    await client.auth.verifyOTP(
      email: email.trim(),
      token: code.trim(),
      type: OtpType.recovery,
    );
    await client.auth.updateUser(UserAttributes(password: newPassword));
  }

  static Future<bool> signInWithGoogle() async {
    return client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: SupabaseConfig.redirectUrl,
    );
  }

  static Future<void> signOut() async {
    if (!_ready) {
      await SecureLocalStorage.clearPersistedSession();
      return;
    }
    try {
      await client.auth.signOut();
    } finally {
      await SecureLocalStorage.clearPersistedSession();
    }
  }

  static Future<void> wipeLocalSession() =>
      SecureLocalStorage.clearPersistedSession();

  static Future<JsonMap?> fetchProfile(String userId) async {
    if (!_ready || userId.isEmpty) return null;
    final res = await client
        .from('profiles')
        .select('display_name, show_on_leaderboard')
        .eq('id', userId)
        .maybeSingle();
    final map = res == null ? null : JsonMap.from(res);

    if (map != null) {
      try {
        final peRes = await client
            .from('profiles')
            .select('parent_email')
            .eq('id', userId)
            .maybeSingle();
        final pe = peRes?['parent_email']?.toString().trim() ?? '';
        if (pe.isNotEmpty) map['parent_email'] = pe;
      } catch (_) {}
    }
    return map;
  }

  /// Reads parent_email saved in Supabase Auth user_metadata (persists across logins/reinstalls).
  static Future<String> fetchUserMetadataParentEmail() async {
    if (!_ready) return '';
    final cached =
        (currentUser?.userMetadata?['parent_email']?.toString() ?? '').trim();
    if (isValidEmail(cached)) return cached;
    try {
      final res = await client.auth.getUser();
      final fresh =
          (res.user?.userMetadata?['parent_email']?.toString() ?? '').trim();
      if (isValidEmail(fresh)) return fresh;
    } catch (_) {}
    return '';
  }

  /// Saves parent_email to Supabase Auth user_metadata (no schema change needed)
  /// plus best-effort updates on onboarding/profiles if those columns exist.
  static Future<bool> saveParentEmail({
    required String userId,
    required String parentEmail,
  }) async {
    final clean = parentEmail.trim();
    if (!_ready || userId.isEmpty || !isValidEmail(clean)) return false;

    bool savedAny = false;
    try {
      await client.auth.updateUser(
        UserAttributes(data: {'parent_email': clean}),
      );
      savedAny = true;
    } catch (_) {}

    try {
      await client
          .from('onboarding')
          .update({'parent_email': clean})
          .eq('user_id', userId);
      savedAny = true;
    } catch (_) {}

    try {
      await client
          .from('profiles')
          .update({'parent_email': clean})
          .eq('id', userId);
      savedAny = true;
    } catch (_) {}

    return savedAny;
  }

  /// Reads long-term journey state (plan choice 0..3, study days, last milestone) from user_metadata.
  static Future<RemoteJourneyState> fetchJourneyMetadata() async {
    if (!_ready) return const RemoteJourneyState();
    Map<String, dynamic>? meta = currentUser?.userMetadata;
    if (meta == null ||
        (!meta.containsKey('study_plan') &&
            !meta.containsKey('journey_study_days'))) {
      try {
        final res = await client.auth.getUser();
        meta = res.user?.userMetadata ?? meta;
      } catch (_) {}
    }
    if (meta == null) return const RemoteJourneyState();
    final planIdx = (meta['study_plan'] as num?)?.toInt();
    final days = (meta['journey_study_days'] as num?)?.toInt() ?? 0;
    final ms = (meta['journey_last_milestone'] as num?)?.toInt() ?? 0;
    return RemoteJourneyState(
      studyPlanIndex:
          planIdx != null && planIdx >= 0 && planIdx <= 3 ? planIdx : null,
      studyDays: days < 0 ? 0 : days,
      lastMilestone: ms < 0 ? 0 : ms,
    );
  }

  /// Persists the exact plan choice (0..3), cumulative study days, and last auto-promoted milestone
  /// to Supabase Auth user_metadata and the onboarding table.
  static Future<bool> saveJourneyState({
    required String userId,
    required int studyPlanIndex,
    required int journeyStudyDays,
    required int journeyLastMilestone,
  }) async {
    if (!_ready || userId.isEmpty) return false;
    final exactPlan = studyPlanIndex.clamp(0, 3);
    final clampedDbPlan = studyPlanIndex.clamp(0, 2);
    final safeDays = journeyStudyDays < 0 ? 0 : journeyStudyDays;
    final safeMilestone = journeyLastMilestone < 0 ? 0 : journeyLastMilestone;

    bool savedAny = false;
    try {
      await client.auth.updateUser(
        UserAttributes(
          data: {
            'study_plan': exactPlan,
            'journey_study_days': safeDays,
            'journey_last_milestone': safeMilestone,
          },
        ),
      );
      savedAny = true;
    } catch (_) {}

    // Safe onboarding update compatible with either 0..2 or 0..3 DB constraints
    try {
      await client
          .from('onboarding')
          .update({'study_plan': exactPlan})
          .eq('user_id', userId);
      savedAny = true;
    } catch (_) {
      try {
        await client
            .from('onboarding')
            .update({'study_plan': clampedDbPlan})
            .eq('user_id', userId);
        savedAny = true;
      } catch (_) {}
    }

    // Optional journey columns (requires the SQL snippet above; silently skipped otherwise)
    try {
      await client.from('onboarding').update({
        'journey_study_days': safeDays,
        'journey_last_milestone': safeMilestone,
      }).eq('user_id', userId);
    } catch (_) {}

    return savedAny;
  }

  static Future<void> updateProfile({
    required String userId,
    String? displayName,
    bool? showOnLeaderboard,
  }) async {
    if (!_ready || userId.isEmpty) return;
    final JsonMap payload = {};
    if (displayName != null) {
      final clean = displayName.trim();
      if (!isValidDisplayName(clean)) {
        throw const FormatException('Display name must be 2 to 24 characters.');
      }
      payload['display_name'] = clean;
    }
    if (showOnLeaderboard != null) {
      payload['show_on_leaderboard'] = showOnLeaderboard;
    }
    if (payload.isEmpty) return;
    await client.from('profiles').update(payload).eq('id', userId);
  }

  static Future<JsonMap?> fetchOnboarding(String userId) async {
    if (!_ready || userId.isEmpty) return null;
    final res = await client
        .from('onboarding')
        .select()
        .eq('user_id', userId)
        .maybeSingle();
    return res == null ? null : JsonMap.from(res);
  }

  /// Note: birth_year keeps a safe fallback (2008) in case the DB column is NOT NULL.
  static Future<void> upsertOnboarding({
    required String userId,
    required String heardFrom,
    required int birthYear,
    required List<String> exams,
    required String studyFrequency,
    required String singleGoDuration,
    required List<String> distractions,
    required String phoneUsage,
    required int dailyGoalHours,
    required int studyPlan,
  }) async {
    if (!_ready || userId.isEmpty) return;
    await client.from('onboarding').upsert(
      {
        'user_id': userId,
        'heard_from': heardFrom,
        'birth_year': birthYear > 0 ? birthYear : 2008,
        'exams': exams,
        'study_frequency': studyFrequency,
        'single_go_duration': singleGoDuration,
        'distractions': distractions,
        'phone_usage': phoneUsage,
        'daily_goal_hours': dailyGoalHours.clamp(1, 24),
        'study_plan': studyPlan.clamp(0, 2),
      },
      onConflict: 'user_id',
    );
  }

  static Future<void> updateStudyPreferences({
    required String userId,
    int? studyPlan,
    int? dailyGoalHours,
  }) async {
    if (!_ready || userId.isEmpty) return;
    final JsonMap payload = {};
    if (studyPlan != null) payload['study_plan'] = studyPlan.clamp(0, 2);
    if (dailyGoalHours != null) {
      payload['daily_goal_hours'] = dailyGoalHours.clamp(1, 24);
    }
    if (payload.isEmpty) return;
    await client.from('onboarding').update(payload).eq('user_id', userId);
  }

  static Future<RemoteStats?> fetchUserStats(String userId) async {
    if (!_ready || userId.isEmpty) return null;
    final res = await client
        .from('user_stats')
        .select('total_focus_seconds, completed_blocks')
        .eq('user_id', userId)
        .maybeSingle();
    if (res == null) return null;
    return RemoteStats(
      totalFocusSeconds: (res['total_focus_seconds'] as num?)?.toInt() ?? 0,
      completedBlocks: (res['completed_blocks'] as num?)?.toInt() ?? 0,
    );
  }

  /// Fetches up to 365 days of focus sessions to populate Weekly Rhythm, 14-day chart,
  /// streak break checks, and cumulative study-day journey progress.
  static Future<List<FocusSessionEntry>> fetchRecentFocusSessions(
    String userId, {
    int days = 365,
  }) async {
    if (!_ready || userId.isEmpty) return [];
    final cutoff = DateTime.now().toUtc().subtract(Duration(days: days));
    List<dynamic> rows;
    try {
      rows = await client
          .from('focus_sessions')
          .select('*')
          .eq('user_id', userId)
          .gte('started_at', cutoff.toIso8601String())
          .order('started_at', ascending: false)
          .limit(1000);
    } catch (_) {
      rows = await client
          .from('focus_sessions')
          .select('*')
          .eq('user_id', userId)
          .limit(1000);
    }

    final out = <FocusSessionEntry>[];
    for (final raw in rows) {
      if (raw is! Map) continue;
      final m = JsonMap.from(raw);
      final id = m['id']?.toString() ?? '';
      final startedRaw = (m['started_at'] ??
              m['started_at_utc'] ??
              m['created_at'] ??
              '')
          .toString();
      final started = DateTime.tryParse(startedRaw)?.toUtc();
      final dur = (m['duration_seconds'] as num?)?.toInt() ??
          (m['duration'] as num?)?.toInt() ??
          0;
      if (started == null || dur <= 0) continue;
      if (started.isBefore(cutoff)) continue;
      out.add(FocusSessionEntry(
        id: id,
        userId: userId,
        startedAtUtc: started,
        durationSeconds: dur.clamp(1, 14400),
        completed: m['completed'] as bool? ?? true,
        synced: true,
      ));
    }
    return out;
  }

  static Future<StringSet> syncFocusSessions(
      List<FocusSessionEntry> candidates) async {
    if (!_ready || candidates.isEmpty) return {};
    final nowUtc = DateTime.now().toUtc();
    final cutoff = nowUtc.subtract(const Duration(days: 7));

    final valid = candidates.where((s) {
      if (s.id.isEmpty || s.userId.isEmpty) return false;
      if (s.durationSeconds < 1 || s.durationSeconds > 14400) return false;
      if (s.startedAtUtc.isBefore(cutoff)) return false;
      if (s.endedAtUtc.isAfter(nowUtc)) return false;
      return true;
    }).toList();

    if (valid.isEmpty) return {};

    await client.from('focus_sessions').upsert(
          valid.map((s) => s.toSupabaseMap()).toList(),
          onConflict: 'id',
          ignoreDuplicates: true,
        );
    return valid.map((s) => s.id).toSet();
  }

  static Future<LeaderboardList> fetchLeaderboard({int maxRows = 50}) async {
    if (!_ready) return [];
    final res =
        await client.rpc('get_leaderboard', params: {'max_rows': maxRows});
    if (res is! List) return [];
    return res
        .whereType()
        .map((m) => LeaderboardRow.fromMap(JsonMap.from(m)))
        .toList();
  }

  /// Deletes the current user's account from Supabase DB & Auth (via `delete_user_account` RPC).
  /// Falls back to removing owned table rows and clearing metadata if RPC isn't installed yet.
  static Future<DeleteAccountResult> deleteAccount(String userId) async {
    if (!_ready || userId.isEmpty) {
      await SecureLocalStorage.clearPersistedSession();
      return const DeleteAccountResult(deletedFromAuth: false);
    }

    bool deletedFromAuth = false;
    try {
      await client.rpc('delete_user_account');
      deletedFromAuth = true;
    } catch (_) {
      // Fallback cleanup across user-owned tables if delete_user_account() RPC isn't deployed
      for (final table in const [
        'focus_sessions',
        'force_exits',
        'onboarding',
        'user_stats',
      ]) {
        try {
          await client.from(table).delete().eq('user_id', userId);
        } catch (_) {}
      }
      try {
        await client.from('profiles').delete().eq('id', userId);
      } catch (_) {}
      try {
        await client.auth.updateUser(
          UserAttributes(
            data: {
              'parent_email': null,
              'study_plan': null,
              'journey_study_days': null,
              'journey_last_milestone': null,
              'display_name': null,
            },
          ),
        );
      } catch (_) {}
    }

    try {
      await client.auth.signOut();
    } catch (_) {}
    await SecureLocalStorage.clearPersistedSession();

    return DeleteAccountResult(deletedFromAuth: deletedFromAuth);
  }

  // ===== Server-Side Emergency Stop (never stores or logs codes) =====

  static String extractEdgeStatus(dynamic data) {
    if (data is Map) {
      return data['status']?.toString() ?? '';
    }
    if (data is String && data.trim().startsWith('{')) {
      try {
        final decoded = jsonDecode(data);
        if (decoded is Map) return decoded['status']?.toString() ?? '';
      } catch (_) {}
    }
    return '';
  }

  static Future<String> sendEmergencyStopCode(String parentEmail) async {
    final res = await client.functions.invoke(
      'emergency-stop',
      body: {
        'action': 'send',
        'parentEmail': parentEmail.trim(),
      },
    );
    return extractEdgeStatus(res.data);
  }

  static Future<String> verifyEmergencyStopCode(String code) async {
    final res = await client.functions.invoke(
      'emergency-stop',
      body: {
        'action': 'verify',
        'code': code.trim(),
      },
    );
    return extractEdgeStatus(res.data);
  }

  static Future<int> fetchForceExitsLeft() async {
    final res = await client.rpc('force_exits_left');
    return (res as num).toInt();
  }

  static Future<int> useForceExit({
    required String id,
    DateTime? usedAtUtc,
  }) async {
    final JsonMap params = {'p_id': id};
    if (usedAtUtc != null) {
      params['p_used_at'] = usedAtUtc.toUtc().toIso8601String();
    }
    final res = await client.rpc('use_force_exit', params: params);
    return (res as num).toInt();
  }

  static String friendlyError(Object e) {
    if (e is FormatException) return e.message;
    if (e is AuthException) return e.message;
    if (e is PostgrestException) return e.message;
    if (e is FunctionException) {
      final st = extractEdgeStatus(e.details);
      if (st.isNotEmpty) return st;
      return e.reasonPhrase ?? 'Server error. Please try again.';
    }
    final msg = e.toString().replaceFirst('Exception: ', '');
    if (msg.contains('SocketException') || msg.contains('Failed host lookup')) {
      return 'No internet connection. Check your network and try again.';
    }
    return msg;
  }
}
