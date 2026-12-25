import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/features/auth/screens/permissions_setup_screen.dart';
import 'package:riodart/features/onboarding/screens/onboarding_screen.dart';
import 'package:riodart/features/shell/main_shell.dart';
import 'package:riodart/services/app_state.dart';
import 'package:riodart/services/auth_service.dart';
import 'package:riodart/widgets/riodart_logo.dart';

typedef DraftJsonMap = Map<String, dynamic>;

enum AuthMode { login, signUp, verifySignupOtp, forgotPassword, resetOtp }

class PendingOnboardingDraft {
  static const String _key = 'riodart_pending_onboarding_v3';
  static const String _loginPermsKey = 'riodart_pending_login_permissions';

  final String displayName;
  final String heardFrom;
  final String currentClass;
  final String board;
  final List<String> exams;
  final String studyFrequency;
  final String singleGoDuration;
  final List<String> distractions;
  final String phoneUsage;
  final int dailyStudyHours;
  final int planIndex;
  final String parentEmail;
  final List<String> blockedPackages;

  const PendingOnboardingDraft({
    required this.displayName,
    required this.heardFrom,
    required this.currentClass,
    required this.board,
    required this.exams,
    required this.studyFrequency,
    required this.singleGoDuration,
    required this.distractions,
    required this.phoneUsage,
    required this.dailyStudyHours,
    required this.planIndex,
    required this.parentEmail,
    this.blockedPackages = const [],
  });

  DraftJsonMap toMap() => {
        'displayName': displayName,
        'heardFrom': heardFrom,
        'currentClass': currentClass,
        'board': board,
        'exams': exams,
        'studyFrequency': studyFrequency,
        'singleGoDuration': singleGoDuration,
        'distractions': distractions,
        'phoneUsage': phoneUsage,
        'dailyStudyHours': dailyStudyHours,
        'planIndex': planIndex,
        'parentEmail': parentEmail,
        'blockedPackages': blockedPackages,
      };

  factory PendingOnboardingDraft.fromMap(DraftJsonMap m) =>
      PendingOnboardingDraft(
        displayName: m['displayName'] as String? ?? '',
        heardFrom: m['heardFrom'] as String? ?? '',
        currentClass: m['currentClass'] as String? ?? '',
        board: m['board'] as String? ?? '',
        exams: (m['exams'] as List?)?.map((e) => e.toString()).toList() ?? [],
        studyFrequency: m['studyFrequency'] as String? ?? '',
        singleGoDuration: m['singleGoDuration'] as String? ?? '',
        distractions:
            (m['distractions'] as List?)?.map((e) => e.toString()).toList() ??
                [],
        phoneUsage: m['phoneUsage'] as String? ?? '',
        dailyStudyHours: (m['dailyStudyHours'] as num?)?.toInt() ?? 2,
        planIndex: (m['planIndex'] as num?)?.toInt() ?? 1,
        parentEmail: m['parentEmail'] as String? ?? '',
        blockedPackages: (m['blockedPackages'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            [],
      );

  static Future<void> save(PendingOnboardingDraft draft) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(draft.toMap()));
  }

  static Future<PendingOnboardingDraft?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return null;
    try {
      return PendingOnboardingDraft.fromMap(
        DraftJsonMap.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }

  static Future<void> setPendingLoginPermissions(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value) {
      await prefs.setBool(_loginPermsKey, true);
    } else {
      await prefs.remove(_loginPermsKey);
    }
  }

  static Future<bool> consumePendingLoginPermissions() async {
    final prefs = await SharedPreferences.getInstance();
    final flag = prefs.getBool(_loginPermsKey) ?? false;
    if (flag) await prefs.remove(_loginPermsKey);
    return flag;
  }

  static Future<bool> applyIfPresent(AppState state) async {
    final draft = await load();
    if (draft == null) return false;
    final plan = StudyPlanType
        .values[draft.planIndex.clamp(0, StudyPlanType.values.length - 1)];
    await state.completeOnboarding(
      displayName: draft.displayName,
      heardFrom: draft.heardFrom,
      currentClass: draft.currentClass,
      board: draft.board,
      exams: draft.exams,
      studyFrequency: draft.studyFrequency,
      singleGoDuration: draft.singleGoDuration,
      distractions: draft.distractions,
      phoneUsage: draft.phoneUsage,
      dailyStudyHours: draft.dailyStudyHours,
      plan: plan,
      parentEmail: draft.parentEmail,
      initialBlockedPackages: draft.blockedPackages,
    );
    await clear();
    return true;
  }
}

class AuthFlowScreen extends StatefulWidget {
  final AuthMode initialMode;
  final PendingOnboardingDraft? pendingDraft;

  const AuthFlowScreen({
    super.key,
    this.initialMode = AuthMode.login,
    this.pendingDraft,
  });

  @override
  State<AuthFlowScreen> createState() => _AuthFlowScreenState();
}

class _AuthFlowScreenState extends State<AuthFlowScreen> {
  late AuthMode _mode;
  bool _loading = false;
  bool _obscurePassword = true;
  bool _routing = false;
  String? _error;
  String? _info;

  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = AppStateScope.of(context);
    if (state.isAuthenticated && !_routing) {
      _routing = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _finishAfterAuth());
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _newPassCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _finishAfterAuth() async {
    if (!mounted) return;
    final state = AppStateScope.of(context);
    await state.initializedFuture;
    if (!mounted) return;

    final fromExistingLogin =
        _mode == AuthMode.login || _mode == AuthMode.resetOtp;
    final hadLoginFlag =
        await PendingOnboardingDraft.consumePendingLoginPermissions();

    // New user completing Sign Up with their freshly collected onboarding draft
    if (widget.pendingDraft != null && !fromExistingLogin) {
      final d = widget.pendingDraft!;
      final plan = StudyPlanType
          .values[d.planIndex.clamp(0, StudyPlanType.values.length - 1)];
      await state.completeOnboarding(
        displayName: d.displayName,
        heardFrom: d.heardFrom,
        currentClass: d.currentClass,
        board: d.board,
        exams: d.exams,
        studyFrequency: d.studyFrequency,
        singleGoDuration: d.singleGoDuration,
        distractions: d.distractions,
        phoneUsage: d.phoneUsage,
        dailyStudyHours: d.dailyStudyHours,
        plan: plan,
        parentEmail: d.parentEmail,
        initialBlockedPackages: d.blockedPackages,
      );
      await PendingOnboardingDraft.clear();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const MainShell()),
        (_) => false,
      );
      return;
    }

    // Existing account login (email/password, recovery, or Google returning user):
    // skip onboarding and show ONLY the Permissions screen while details stay saved.
    if (fromExistingLogin || state.hasCompletedOnboarding || hadLoginFlag) {
      await PendingOnboardingDraft.clear();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => const PermissionsSetupScreen(),
        ),
        (_) => false,
      );
      return;
    }

    final applied = await PendingOnboardingDraft.applyIfPresent(state);
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => applied
            ? const MainShell()
            : const OnboardingScreen(isAlreadyAuthenticated: true),
      ),
      (_) => false,
    );
  }

  Future<void> _run(Future<void> Function() action) async {
    if (!SupabaseConfig.isConfigured || !AuthService.isInitialized) {
      setState(() {
        _error =
            'Supabase is not configured. Rebuild with SUPABASE_URL and SUPABASE_KEY.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _info = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) {
        setState(() => _error = AuthService.friendlyError(e));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    if (!AuthService.isValidEmail(email)) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }

    switch (_mode) {
      case AuthMode.login:
        if (!AuthService.isValidPassword(_passCtrl.text)) {
          setState(() => _error = 'Password must be at least 8 characters.');
          return;
        }
        await _run(() async {
          await AuthService.signInWithEmail(
            email: email,
            password: _passCtrl.text,
          );
          if (!mounted) return;
          if (!_routing) {
            _routing = true;
            await _finishAfterAuth();
          }
        });
        break;

      case AuthMode.signUp:
        if (!AuthService.isValidPassword(_passCtrl.text)) {
          setState(() => _error = 'Password must be at least 8 characters.');
          return;
        }
        await _run(() async {
          final res = await AuthService.signUpWithEmail(
            email: email,
            password: _passCtrl.text,
            displayName: widget.pendingDraft?.displayName,
          );
          if (res.session != null && !_routing) {
            _routing = true;
            await _finishAfterAuth();
          } else if (mounted) {
            setState(() {
              _mode = AuthMode.verifySignupOtp;
              _codeCtrl.clear();
              _info = 'We sent a verification code to $email.';
            });
          }
        });
        break;

      case AuthMode.verifySignupOtp:
        final code = _codeCtrl.text.trim();
        if (code.isEmpty) {
          setState(
              () => _error = 'Enter the verification code from your email.');
          return;
        }
        await _run(() async {
          await AuthService.verifyEmailCode(
            email: email,
            code: code,
            type: OtpType.signup,
          );
          if (!mounted) return;
          if (!_routing) {
            _routing = true;
            await _finishAfterAuth();
          }
        });
        break;

      case AuthMode.forgotPassword:
        await _run(() async {
          await AuthService.sendPasswordResetCode(email);
          if (mounted) {
            setState(() {
              _mode = AuthMode.resetOtp;
              _codeCtrl.clear();
              _newPassCtrl.clear();
              _info = 'Recovery code sent to $email.';
            });
          }
        });
        break;

      case AuthMode.resetOtp:
        final code = _codeCtrl.text.trim();
        if (code.isEmpty) {
          setState(() => _error = 'Enter the recovery code from your email.');
          return;
        }
        if (!AuthService.isValidPassword(_newPassCtrl.text)) {
          setState(
              () => _error = 'New password must be at least 8 characters.');
          return;
        }
        await _run(() async {
          await AuthService.verifyRecoveryAndSetPassword(
            email: email,
            code: code,
            newPassword: _newPassCtrl.text,
          );
          if (!mounted) return;
          if (!_routing) {
            _routing = true;
            await _finishAfterAuth();
          }
        });
        break;
    }
  }

  Future<void> _googleSignIn() async {
    if (widget.pendingDraft != null) {
      await PendingOnboardingDraft.save(widget.pendingDraft!);
      await PendingOnboardingDraft.setPendingLoginPermissions(false);
    } else {
      await PendingOnboardingDraft.setPendingLoginPermissions(true);
    }
    await _run(() async {
      await AuthService.signInWithGoogle();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final title = switch (_mode) {
      AuthMode.login => 'Welcome back',
      AuthMode.signUp => 'Create your account',
      AuthMode.verifySignupOtp => 'Verify your email',
      AuthMode.forgotPassword => 'Reset password',
      AuthMode.resetOtp => 'Enter recovery code',
    };

    final subtitle = switch (_mode) {
      AuthMode.login => 'Sign in to sync your focus sessions and rankings.',
      AuthMode.signUp => 'Secure your streaks and sword rank across devices.',
      AuthMode.verifySignupOtp =>
        'Type the code sent to your email address (no link needed).',
      AuthMode.forgotPassword =>
        'We will email a one-time recovery code to reset your password.',
      AuthMode.resetOtp =>
        'Enter the code from your email and choose a new password (8+ chars).',
    };

    final cta = switch (_mode) {
      AuthMode.login => 'Log In',
      AuthMode.signUp => 'Create Account',
      AuthMode.verifySignupOtp => 'Verify & Continue',
      AuthMode.forgotPassword => 'Send Recovery Code',
      AuthMode.resetOtp => 'Update Password',
    };

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const RiodartLogo(size: 36),
                  const SizedBox(width: 10),
                  Text(
                    'Riodart',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4,
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.lightTextPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 6),
              Text(subtitle, style: TextStyle(color: muted, fontSize: 14)),
              if (!SupabaseConfig.isConfigured) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.amber.withAlpha(28),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Warning: Build is missing SUPABASE_URL / SUPABASE_KEY dart-defines.',
                    style:
                        TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              TextField(
                controller: _emailCtrl,
                enabled: !_loading &&
                    _mode != AuthMode.verifySignupOtp &&
                    _mode != AuthMode.resetOtp,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email address',
                  hintText: 'you@gmail.com',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
              ),
              if (_mode == AuthMode.login || _mode == AuthMode.signUp) ...[
                const SizedBox(height: 14),
                TextField(
                  controller: _passCtrl,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password (8+ characters)',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
              ],
              if (_mode == AuthMode.verifySignupOtp ||
                  _mode == AuthMode.resetOtp) ...[
                const SizedBox(height: 14),
                TextField(
                  controller: _codeCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Verification code',
                    hintText: 'Type the code from your email',
                    prefixIcon: Icon(Icons.pin_outlined),
                  ),
                ),
              ],
              if (_mode == AuthMode.resetOtp) ...[
                const SizedBox(height: 14),
                TextField(
                  controller: _newPassCtrl,
                  obscureText: _obscurePassword,
                  decoration: const InputDecoration(
                    labelText: 'New password (8+ characters)',
                    prefixIcon: Icon(Icons.lock_reset_rounded),
                  ),
                ),
              ],
              if (_mode == AuthMode.login)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _loading
                        ? null
                        : () => setState(() {
                              _mode = AuthMode.forgotPassword;
                              _error = null;
                              _info = null;
                            }),
                    child: const Text('Forgot password?'),
                  ),
                ),
              if (_info != null) ...[
                const SizedBox(height: 10),
                Text(
                  _info!,
                  style: TextStyle(
                    color: accent,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: const TextStyle(
                    color: AppColors.coral,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _loading ? null : _submit,
                child: _loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.2),
                      )
                    : Text(cta),
              ),
              if (_mode == AuthMode.verifySignupOtp) ...[
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _loading
                      ? null
                      : () => _run(() async {
                            await AuthService.resendSignupCode(
                                _emailCtrl.text.trim());
                            if (mounted) {
                              setState(() => _info = 'A fresh code was sent.');
                            }
                          }),
                  child: const Text('Resend code'),
                ),
              ],
              if (_mode == AuthMode.login || _mode == AuthMode.signUp) ...[
                const SizedBox(height: 18),
                Row(
                  children: [
                    const Expanded(child: Divider()),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text('OR',
                          style: TextStyle(color: muted, fontSize: 12)),
                    ),
                    const Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _loading ? null : _googleSignIn,
                  icon: const Icon(Icons.g_mobiledata_rounded, size: 28),
                  label: const Text('Continue with Google'),
                ),
              ],
              const SizedBox(height: 18),
              Center(
                child: TextButton(
                  onPressed: _loading
                      ? null
                      : () => setState(() {
                            _error = null;
                            _info = null;
                            _mode = _mode == AuthMode.login
                                ? AuthMode.signUp
                                : AuthMode.login;
                          }),
                  child: Text(
                    _mode == AuthMode.login
                        ? 'New to Riodart? Create an account'
                        : 'Back to Log In',
                    style:
                        TextStyle(color: accent, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
